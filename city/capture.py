from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
import os
from threading import Thread

from playwright.sync_api import sync_playwright

server = ThreadingHTTPServer(
    ("127.0.0.1", 0), partial(SimpleHTTPRequestHandler, directory="build/city")
)
Thread(target=server.serve_forever, daemon=True).start()
with sync_playwright() as pw:
    browser = pw.chromium.launch(
        executable_path=os.getenv("CHROMIUM"),
        args=["--enable-unsafe-swiftshader", "--use-angle=swiftshader"],
    )
    page = browser.new_page(viewport={"width": 1280, "height": 720})
    page.on("console", lambda msg: print(msg.text, flush=True))
    with page.expect_console_message(
        predicate=lambda m: "City ready" in m.text, timeout=90000
    ):
        page.goto(f"http://127.0.0.1:{server.server_port}/")
    page.locator("canvas").focus()
    for key, name in [("1", "air"), ("2", "street")]:
        page.keyboard.press(key)
        page.wait_for_timeout(2400)
        page.screenshot(path=f"city/{name}.jpg", quality=92, timeout=120000)
    browser.close()
server.shutdown()
