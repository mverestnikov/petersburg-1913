"""Small functional smoke for the exported game over localhost.

This deliberately observes canvas pixels before and after real keyboard input;
it is not a substitute for Safari on physical iPhone/iPad hardware.
"""
from contextlib import closing
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from threading import Thread
import os
import sys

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
            page.goto(f"http://127.0.0.1:{server.server_port}/#nevsky/1", wait_until="domcontentloaded")
            page.wait_for_function("() => document.querySelector('canvas') && document.querySelector('canvas').width > 0", timeout=120000)
            page.wait_for_timeout(3000)
            page.locator("#canvas").focus()
            before = page.evaluate("() => document.querySelector('#canvas').toDataURL('image/png')")
            page.keyboard.down("w")
            page.wait_for_timeout(1200)
            page.keyboard.up("w")
            page.keyboard.press("ArrowRight")
            page.wait_for_timeout(500)
            after = page.evaluate("() => document.querySelector('#canvas').toDataURL('image/png')")
            if before == after:
                raise AssertionError("canvas did not change after movement/turn input")
            print("PASS start canvas", flush=True)
            print("PASS keyboard movement changed canvas", flush=True)
            page.goto(f"http://127.0.0.1:{server.server_port}/#vo/1", wait_until="domcontentloaded")
            page.wait_for_timeout(2500)
            vo = page.evaluate("() => document.querySelector('#canvas').toDataURL('image/png')")
            if vo == after:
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
