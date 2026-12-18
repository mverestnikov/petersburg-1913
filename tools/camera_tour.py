import sys
import base64
from pathlib import Path
from web_game import web_game

with web_game(800, 450) as (page, url):
    out = Path("docs/camera")
    out.mkdir(exist_ok=True)
    frames = Path("build/frames")
    frames.mkdir(exist_ok=True)
    routes = {"garden":"w","canal":"a","start":"a","yard":"w","portico":"s","arch":"w"}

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

    for name in sys.argv[1:] or list(routes)+["facade","steps","square"]:
        with page.expect_console_message(predicate=lambda m: "District playable" in m.text):
            page.goto(f"{url}?shot={name}#{name}")
        page.locator("canvas").focus()
        capture(out/f"{name}.jpg", skip=3)
        if name in routes:
            key = routes[name]
            page.keyboard.down(key)
            capture(name, 14)
            page.keyboard.up(key)
        if name in ["start","canal"]:
            # Reload to compare the exact same standing position.
            with page.expect_console_message(predicate=lambda m: "District playable" in m.text):
                page.reload()
            page.locator("canvas").focus()
            for portrait in [False, True]:
                if portrait:
                    page.set_viewport_size({"width":450,"height":800})
                for k in "123":
                    page.keyboard.press(k)
                    capture(out/f"{name}{k}{'p' if portrait else ''}.jpg", skip=8)
            page.set_viewport_size({"width":800,"height":450})
