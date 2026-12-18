import os
import sys
import base64
from pathlib import Path
from web_game import web_game

with web_game(800, 450, os.getenv("WEB_BUILD", "build")) as (page, url):
    out = Path("docs/camera")
    out.mkdir(exist_ok=True)
    frames = Path("build/frames")
    frames.mkdir(exist_ok=True)
    routes = {"garden":"w","quay":"a","start":"a","yard":"w","portico":"s","arch":"w"}

    def capture(dest, count=1, skip=0):
        data = page.evaluate("""async ([count,skip]) => {
            const images=[];
            for(let i=0;i<skip+count;i++){
                await new Promise(requestAnimationFrame);
                if(i>=skip) images.push(document.querySelector('canvas').toDataURL('image/jpeg',.94));
            }
            return images;
        }""", [count, skip])
        for i, uri in enumerate(data):
            path = dest if count==1 else frames/f"{dest}-{i:02}.jpg"
            path.write_bytes(base64.b64decode(uri.split(",")[1]))
        print(dest, count, flush=True)

    with page.expect_console_message(predicate=lambda m: "District playable" in m.text):
        page.goto(url)
    page.locator("canvas").focus()

    def visit(name, view=2, suffix=""):
        page.evaluate("link => { location.hash = link }", f"{name}/{view}")
        capture(out / f"{name}{suffix}.jpg", skip=3)

    for name in sys.argv[1:] or ["start","canal","arch","garden","quay","yard","portico","facade","steps","square","entry"]:
        if name in ["start","canal"]:
            for portrait in [False, True]:
                if portrait:
                    page.set_viewport_size({"width":450,"height":800})
                for k in [1,2,3]:
                    visit(name, k, f"{k}{'p' if portrait else ''}")
            page.set_viewport_size({"width":800,"height":450})
        if name == "start":
            page.evaluate("location.hash='start/1'")
            page.keyboard.down("=")
            capture(out/"suit.jpg",skip=8)
            page.keyboard.up("=")
        if name == "entry":
            visit(name, 1)
        elif name != "canal":
            visit(name)
        if name in routes:
            key = routes[name]
            page.keyboard.down(key)
            capture(name, 14)
            page.keyboard.up(key)
