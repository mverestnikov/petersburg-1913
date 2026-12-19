"""Median synchronized frame interval in ms during keyboard movement."""
import statistics
import sys
from web_game import web_game

with web_game(640, 360, sys.argv[1] if len(sys.argv)>1 else "build") as (page, url):
    with page.expect_console_message(predicate=lambda m: "District playable" in m.text):
        page.goto(url)
    page.locator("canvas").focus()
    for key in ["s","w"]:
        page.keyboard.down(key)
        times = page.evaluate("""async () => {
          const gl=document.querySelector('canvas').getContext('webgl2');
          const pixel=new Uint8Array(4), samples=[];
          for (let i=0;i<10;i++){
            await new Promise(resolve=>requestAnimationFrame(resolve));
            gl.readPixels(0,0,1,1,gl.RGBA,gl.UNSIGNED_BYTE,pixel);
            samples.push(performance.now());
          }
          return samples.slice(3).map((t,i)=>t-samples[i+2])
        }""")
        print(key, statistics.median(times), times, flush=True)
        page.keyboard.up(key)
