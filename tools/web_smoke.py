"""Small functional smoke for the exported game over localhost.

This deliberately observes canvas pixels before and after real keyboard input;
it is not a substitute for Safari on physical iPhone/iPad hardware.
"""
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from threading import Thread
import os
import sys
import io

from PIL import Image, ImageChops, ImageStat

from playwright.sync_api import sync_playwright


def main() -> int:
    root = Path(sys.argv[1] if len(sys.argv) > 1 else "build").resolve()
    if not (root / "index.html").is_file():
        raise SystemExit(f"missing Web export: {root / 'index.html'}")
    server = ThreadingHTTPServer(("127.0.0.1", 0), partial(SimpleHTTPRequestHandler, directory=str(root)))
    Thread(target=server.serve_forever, daemon=True).start()
    errors = []
    try:
        with sync_playwright() as pw:
            browser = pw.chromium.launch(
                executable_path=os.getenv("CHROMIUM", "/usr/bin/chromium"),
                args=["--enable-unsafe-swiftshader", "--use-angle=swiftshader"],
            )
            page = browser.new_page(viewport={"width": 960, "height": 540}, device_scale_factor=1)
            page.on("pageerror", lambda error: errors.append(str(error)))
            page.on("console", lambda msg: errors.append(msg.text) if "ERROR" in msg.text.upper() else None)
            with page.expect_console_message(predicate=lambda m: "District playable" in m.text, timeout=120000):
                page.goto(f"http://127.0.0.1:{server.server_port}/#nevsky/1", wait_until="domcontentloaded")
            page.wait_for_function("() => document.querySelectorAll('canvas').length > 0 && document.querySelector('canvas').width > 0", timeout=120000)
            print("title=", page.title(), "url=", page.url, "canvas_count=", page.locator("canvas").count(), flush=True)
            canvas = page.locator("canvas").first
            canvas.focus()

            def frame():
                return Image.open(io.BytesIO(canvas.screenshot())).convert("RGB")

            def difference(a, b):
                return ImageStat.Stat(ImageChops.difference(a, b)).mean[0]

            before = frame()
            page.wait_for_timeout(500)
            control = frame()
            page.keyboard.down("w")
            page.wait_for_timeout(1200)
            page.keyboard.up("w")
            moved = frame()
            if difference(before, control) > 3:
                raise AssertionError("control frames unstable before input")
            if difference(control, moved) < 8:
                raise AssertionError("canvas did not change after W movement")
            print("PASS W movement changed stable canvas (control=%.2f input=%.2f)" % (difference(before, control), difference(control, moved)), flush=True)
            page.keyboard.down("q")
            page.wait_for_timeout(700)
            page.keyboard.up("q")
            turned = frame()
            if difference(moved, turned) < 8:
                raise AssertionError("canvas did not change after Q camera turn")
            print("PASS Q camera turn changed canvas", flush=True)
            page.goto(f"http://127.0.0.1:{server.server_port}/#vo/1", wait_until="domcontentloaded")
            page.wait_for_timeout(2500)
            vo = frame()
            if difference(turned, vo) < 8:
                raise AssertionError("route transition to #vo did not change canvas")
            print("PASS #nevsky -> #vo route changed canvas", flush=True)
            if errors:
                raise AssertionError("browser errors: " + repr(errors))
            browser.close()
    finally:
        server.shutdown()
        server.server_close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
