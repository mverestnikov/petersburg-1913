from contextlib import contextmanager
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
import os
from threading import Thread

from playwright.sync_api import sync_playwright


@contextmanager
def web_game(width, height, directory="build", has_touch=False, is_mobile=False):
    """Read back complete frames from the WebGL export with software rendering."""

    server = ThreadingHTTPServer(
        ("127.0.0.1", 0),
        partial(SimpleHTTPRequestHandler, directory=directory),
    )
    Thread(target=server.serve_forever, daemon=True).start()
    with sync_playwright() as pw:
        browser = pw.chromium.launch(
            executable_path=os.getenv("CHROMIUM"),
            args=["--enable-unsafe-swiftshader", "--use-angle=swiftshader"],
        )
        page = browser.new_page(viewport={"width": width, "height": height},
                                device_scale_factor=1, has_touch=has_touch, is_mobile=is_mobile)
        # Retain the completed WebGL frame for readback even between animation frames.
        page.add_init_script("""
            const get = HTMLCanvasElement.prototype.getContext;
            HTMLCanvasElement.prototype.getContext = function(kind, opts) {
                if (kind === 'webgl2') opts = {...opts, preserveDrawingBuffer: true};
                return get.call(this, kind, opts);
            };
        """)
        errors = []

        def log(msg):
            print(msg.text, flush=True)
            if "SHADER ERROR" in msg.text or "SCRIPT ERROR" in msg.text:
                errors.append(msg.text)

        page.on("console", log)
        page.on("pageerror", lambda error: errors.append(str(error)))
        page.set_default_timeout(120000)
        try:
            yield page, f"http://127.0.0.1:{server.server_port}/"
            assert not errors, errors
        finally:
            browser.close()
            server.shutdown()
            server.server_close()
