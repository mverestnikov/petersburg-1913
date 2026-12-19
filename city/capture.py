import sys
import base64
from pathlib import Path
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
import os
from threading import Thread

from playwright.sync_api import sync_playwright

catalogue = "--catalogue" in sys.argv
folder = "catalogue/" if catalogue else ""
names = (
    ["classic", "eclectic", "modern", "neo", "market", "corner"]
    if catalogue
    else [
        "air",
        "street",
        "canal",
        "quay",
        "roofs",
        "shops",
        "water",
        "facade",
        "detail",
        "seams",
        "park",
        "kiosk",
        "poster", "singer", "kazan", "globe", "square", "entrance", "portico", "balconies", "arch-front", "arch-yard", "arch-vault", "tower",
    ]
)
server = ThreadingHTTPServer(
    ("127.0.0.1", 0),
    partial(SimpleHTTPRequestHandler, directory="build/city/" + folder),
)
Thread(target=server.serve_forever, daemon=True).start()
with sync_playwright() as pw:
    browser = pw.chromium.launch(
        executable_path=os.getenv("CHROMIUM"),
        args=["--enable-unsafe-swiftshader", "--use-angle=swiftshader"],
    )
    page = browser.new_page(viewport={"width": 1280, "height": 720})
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
    with page.expect_console_message(
        predicate=lambda m: "City ready" in m.text, timeout=90000
    ):
        page.goto(f"http://127.0.0.1:{server.server_port}/")
    page.set_default_timeout(120000)
    page.locator("canvas").focus()
    for key, name in enumerate(names, 1):
        if "--arches" in sys.argv and key < 21:
            continue
        if "--balconies" in sys.argv and name not in ("balconies", "arch-front", "arch-yard", "arch-vault", "tower","facade"):
            continue
        if "--landmarks" in sys.argv and key < 14:
            continue
        page.keyboard.press(str(key % 10) if key <= 10 else "pktzcxvbnmfghj"[key - 11])
        uri = page.evaluate("""() => new Promise(resolve =>
            requestAnimationFrame(() => requestAnimationFrame(() =>
                resolve(document.querySelector('canvas').toDataURL('image/jpeg', 0.94))
            )))""")
        data = base64.b64decode(uri.split(",")[1])
        assert len(data) > 25000, name
        Path(f"city/{folder}{name}.jpg").write_bytes(data)
        print(name, len(data), flush=True)
    browser.close()
    assert not errors, errors
server.shutdown()
