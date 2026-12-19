"""Median synchronized frame interval in ms per district stop, three circuits."""
from statistics import median
import sys

from web_game import web_game


with web_game(640, 360, sys.argv[1] if len(sys.argv) > 1 else "build") as (page, url):
    with page.expect_console_message(predicate=lambda m: "District playable" in m.text):
        page.goto(url)
    page.locator("canvas").focus()
    for run in range(3):
        for view in ["facade/2", "quay/2", "garden/2", "arch/2"]:
            times = page.evaluate("""async view => {
                location.hash = view;
                const gl = document.querySelector('canvas').getContext('webgl2');
                const pixel = new Uint8Array(4), samples = [];
                for (let i=0; i<12; i++) {
                    await new Promise(requestAnimationFrame);
                    gl.readPixels(0,0,1,1,gl.RGBA,gl.UNSIGNED_BYTE,pixel);
                    samples.push(performance.now());
                }
                return samples.slice(5).map((t,i) => t-samples[i+4]);
            }""", view)
            print("RESULT", run, view, round(median(times), 2), flush=True)
