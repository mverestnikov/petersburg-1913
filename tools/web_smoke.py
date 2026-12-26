"""Exercise the exported Godot game on localhost with Chromium WebGL 2."""
import base64
import io
from pathlib import Path
import sys

from PIL import Image, ImageChops, ImageStat

from web_game import web_game


def difference(a, b):
    return sum(ImageStat.Stat(ImageChops.difference(a, b)).mean) / 3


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
        with page.expect_console_message(predicate=lambda m: m.text.strip() == "Model T exited", timeout=25000):
            page.keyboard.press("f")
        frame()
        print("PASS Model T board, drive and exit with keyboard", flush=True)
        if errors:
            raise AssertionError(f"browser errors: {errors}")


if __name__ == "__main__":
    main()
