"""Exercise the exported Godot game on localhost with Chromium WebGL 2."""
import base64
import io
from pathlib import Path
import sys
import time

from PIL import Image, ImageChops, ImageStat

from web_game import web_game


def difference(a, b):
    return sum(ImageStat.Stat(ImageChops.difference(a, b)).mean) / 3


def mobile_button_points(width, height):
    short = min(width, height)
    safe = max(32, min(44, short * .09))
    diameter = max(68, min(84, short * .19))
    y = height - safe - diameter / 2
    exit_y = max(safe + 8, 100)
    return {
        "exit": (width - safe - 52, exit_y + 29),
        "gas": (width - safe - diameter / 2, y),
        "steer": (safe + diameter / 2, y),
        "reverse": (width - safe - diameter * 1.5 - 10, y),
        "brake": (width - safe - diameter / 2, y - diameter - 10),
    }


def cdp_touch(session, phase, points):
    touch_points = [
        {"x": x, "y": y, "id": finger, "radiusX": 8, "radiusY": 8, "force": 1}
        for finger, x, y in points
    ]
    session.send("Input.dispatchTouchEvent", {"type": phase, "touchPoints": touch_points})


def brake_readings(telemetry):
    # A stop from coasting or a cancelled reverse can still be in the
    # browser console queue. Pair only the stop following this brake press.
    applied = None
    for message in telemetry:
        if message.startswith("Model T brake applied speed="):
            applied = message
        elif applied and message.startswith("Model T stopped speed="):
            return applied, message
    return applied, None


def capture_canvas(page, destination, expected_size):
    data = page.evaluate("""async () => {
        await new Promise(requestAnimationFrame);
        await new Promise(requestAnimationFrame);
        return document.querySelector('canvas').toDataURL('image/png').split(',')[1];
    }""")
    destination.write_bytes(base64.b64decode(data))
    image = Image.open(destination).convert("RGB")
    if image.width < 320 or image.height < 320 or max(ImageStat.Stat(image).stddev) < 8:
        raise AssertionError(f"blank or incomplete touch screenshot: {destination}")
    if image.size != expected_size:
        raise AssertionError(f"wrong touch screenshot size {image.size}, expected {expected_size}")
    return image


def gas_fill(image, width, height):
    safe = max(32, min(44, min(width,height)*.09))
    diameter = max(68, min(84, min(width,height)*.19))
    x = int(width-safe-diameter+8)
    y = int(height-safe-diameter+8)
    red,green,blue = image.getpixel((x,y))
    return red+green+blue


def main():
    root = Path(sys.argv[1] if len(sys.argv) > 1 else "build").resolve()
    if not (root / "index.html").is_file():
        raise SystemExit(f"missing Web export in {root}")
    with web_game(640, 360, str(root)) as (page, url):
        page.set_default_timeout(240000)
        errors = []
        page.on("console", lambda msg: errors.append(msg.text) if "ERROR" in msg.text.upper() else None)

        def frame():
            # Read back WebGL itself, after new frames even on a software GPU.
            data = page.evaluate("""async () => {
                for (let i=0; i<3; ++i) await new Promise(requestAnimationFrame);
                return document.querySelector('canvas').toDataURL().split(',')[1];
            }""")
            image = Image.open(io.BytesIO(base64.b64decode(data))).convert("RGB")
            if max(ImageStat.Stat(image).stddev) < 10:
                raise AssertionError(f"blank canvas at {page.url}")
            return image

        def load(fragment):
            # A change of district reloads the document from on_hash_change.
            # A canvas or a different loading screen alone is not success.
            with page.expect_console_message(predicate=lambda m: m.text.strip() == "District playable"):
                page.goto(url + fragment, wait_until="domcontentloaded")
            if not page.url.endswith(fragment):
                raise AssertionError(page.url)
            page.locator("canvas").focus()
            return frame()

        before = load("#start/2")
        control = frame()
        idle = difference(before, control)
        if idle > 3:
            raise AssertionError(f"control frames unstable ({idle:.2f})")
        for key, delay in [("w", 1200), ("q", 700)]:
            page.keyboard.down(key)
            page.wait_for_timeout(delay)
            changed = frame()
            page.keyboard.up(key)
            delta = difference(control, changed)
            if delta < 8:
                raise AssertionError(f"no response to {key} ({delta:.2f})")
            print(f"PASS {key} input (idle={idle:.2f}, change={delta:.2f})", flush=True)
            control = changed

        for fragment in ["#vo/1", "#route/4"]:
            changed = load(fragment)
            if difference(control, changed) < 8:
                raise AssertionError(f"district unchanged at {fragment}")
            print(f"PASS loaded {fragment}", flush=True)
            control = changed
        # This is a direct entry into the combined world. Reload from a
        # different district so the same ready-frame signal is expected.
        load("#vo/1")
        load("#route/4/bolshoy")
        print("PASS loaded #route/4/bolshoy", flush=True)
        load("#vo/1")
        load("#route/4/motor")
        with page.expect_console_message(predicate=lambda m: m.text.strip() == "Model T boarded", timeout=25000):
            page.keyboard.press("f")
        with page.expect_console_message(predicate=lambda m: m.text.strip() == "Model T driven one metre", timeout=25000):
            page.keyboard.down("w")
        # A software GPU can take seconds to draw one frame. Game time
        # advances by at most eight physics ticks per frame, so 1.6 s on
        # the wall clock can still leave the driver moving too fast to exit.
        with page.expect_console_message(
            predicate=lambda m: m.text.strip() == "Model T braked to rest", timeout=90000
        ):
            page.keyboard.down("Space")
            page.keyboard.up("w")
        page.keyboard.up("Space")
        page.locator("canvas").focus()
        with page.expect_console_message(predicate=lambda m: m.text.strip() == "Model T exited", timeout=25000):
            page.keyboard.press("f")
        frame()
        print("PASS Model T board, drive and exit with keyboard", flush=True)
        if errors:
            raise AssertionError(f"browser errors: {errors}")

    # First verify the mobile route picker in a standalone touch context.
    with web_game(390, 844, str(root), has_touch=True, is_mobile=True) as (page, url):
        with page.expect_console_message(predicate=lambda m: m.text.strip() == "District playable", timeout=240000):
            page.goto(url + "#route/4/motor", wait_until="domcontentloaded")
        page.wait_for_function("document.querySelector('canvas')?.width > 0", timeout=240000)
        page.touchscreen.tap(40,40)
        page.wait_for_timeout(350)
        with page.expect_console_message(predicate=lambda m: m.text.strip() == "District playable", timeout=240000):
            page.touchscreen.tap(100,250)
        if not page.url.endswith("#start/4"):
            raise AssertionError(f"touch navigation menu did not open Nevsky: {page.url}")
        print("PASS mobile touch navigation menu opens Nevsky",flush=True)

    # Each orientation gets a fresh browser context and a fresh game instance,
    # isolating the vehicle state and Chromium's touch identifier state.
    viewports = [
        ("iphone-portrait",390,844), ("iphone-landscape",844,390),
        ("ipad-portrait",768,1024), ("ipad-landscape",1024,768),
    ]
    for index, (name, width, height) in enumerate(viewports):
        with web_game(width, height, str(root), has_touch=True, is_mobile=True) as (page, url):
            telemetry=[]
            page.on("console", lambda msg: telemetry.append(msg.text) if msg.text.startswith("Model T ") else None)
            with page.expect_console_message(predicate=lambda m: m.text.strip() == "District playable", timeout=240000):
                page.goto(url + "#route/4/motor", wait_until="domcontentloaded")
            page.wait_for_function("document.querySelector('canvas')?.width > 0", timeout=240000)
            # Walking uses Godot canvas units (1280 x 720, expand).
            scale = min(width / 1280, height / 720)
            page.touchscreen.tap(148 * scale, height - 144 * scale)
            page.wait_for_timeout(250)
            capture_canvas(page, root / f"touch-{name}.png", (width,height))
            # Discard the walking touch's input state before the independent car test.
            with page.expect_console_message(predicate=lambda m: m.text.strip() == "District playable", timeout=240000):
                page.reload(wait_until="domcontentloaded")
            page.wait_for_function("document.querySelector('canvas')?.width > 0", timeout=240000)
            points = mobile_button_points(width, height)
            with page.expect_console_message(predicate=lambda m: m.text.strip() == "Model T boarded", timeout=45000):
                page.touchscreen.tap(*points["exit"])
            session = page.context.new_cdp_session(page)
            cdp_touch(session, "touchStart", [(10, *points["gas"])])
            cdp_touch(session, "touchStart", [(10, *points["gas"]),(11, *points["steer"])])
            with page.expect_console_message(predicate=lambda m: m.text.strip() == "Model T driven one metre", timeout=45000):
                page.wait_for_timeout(1300)
            driven = capture_canvas(page, root / f"touch-{name}-car.png", (width,height))
            if index==0:
                if gas_fill(driven,width,height)<330:
                    raise AssertionError("gas button was not visibly held before rotation")
                page.set_viewport_size({"width":844,"height":390})
                page.wait_for_timeout(700)
                rotated = capture_canvas(page,root/"touch-iphone-rotated-car.png",(844,390))
                if gas_fill(rotated,844,390)>330:
                    raise AssertionError("gas remained held after viewport rotation")
                page.set_viewport_size({"width":width,"height":height})
                page.wait_for_timeout(700)
            cdp_touch(session, "touchEnd", [])
            if index==0:
                cdp_touch(session, "touchStart", [(12, *points["reverse"])])
                page.wait_for_timeout(900)
                cdp_touch(session, "touchCancel", [])
            telemetry.clear()
            cdp_touch(session, "touchStart", [(13, *points["brake"])])
            deadline = time.monotonic() + 45
            applied, stopped = brake_readings(telemetry)
            while not stopped and time.monotonic() < deadline:
                page.wait_for_timeout(100)
                applied, stopped = brake_readings(telemetry)
            if not stopped or abs(float(stopped.split("=")[-1])) > .25:
                raise AssertionError(f"{name} brake did not reach stopped state; telemetry={telemetry[-8:]}")
            cdp_touch(session, "touchCancel", [])
            telemetry.clear()
            page.touchscreen.tap(*points["exit"])
            deadline=time.monotonic()+10
            outcome=None
            while outcome is None and time.monotonic()<deadline:
                outcome=next((t for t in telemetry if t=="Model T exited" or t.startswith("Model T exit blocked:")),None)
                if outcome is None:
                    page.wait_for_timeout(100)
            if outcome!="Model T exited":
                raise AssertionError(f"{name} exit touch result={outcome!r}; telemetry={telemetry[-8:]}")
            print(f"PASS {name} touch board, 2-finger gas + steering, measured brake stop ({applied}; {stopped}), exit; screenshot {width}x{height}", flush=True)

if __name__ == "__main__":
    main()
