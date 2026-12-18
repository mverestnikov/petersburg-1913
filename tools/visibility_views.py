"""Matched WebGL captures with the previous and current district exports."""
import base64
import sys
from pathlib import Path
from web_game import web_game

directory, label = sys.argv[1:3]
out = Path("docs/visibility") / label
out.mkdir(parents=True, exist_ok=True)
views = sys.argv[3:] or ["canal/2", "canal/1", "start/2", "garden/2", "facade/2", "arch/2", "portico/2", "column/2"]
size = (450, 800) if "--portrait" in sys.argv else (800, 450)
views = [v for v in views if v != "--portrait"]
with web_game(*size, directory) as (page, url):
    with page.expect_console_message(predicate=lambda m: "District playable" in m.text):
        page.goto(url)
    for view in views:
        uri = page.evaluate("""async view => {
            location.hash = view;
            for (let i=0; i<6; i++) await new Promise(requestAnimationFrame);
            return document.querySelector("canvas").toDataURL("image/png");
        }""", view)
        path = out / (view.replace("/", "-")+".png")
        path.write_bytes(base64.b64decode(uri.split(",")[1]))
        print(path, flush=True)
