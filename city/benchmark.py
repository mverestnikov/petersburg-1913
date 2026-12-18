"""Measure frame intervals with synchronous readback in the same software browser."""

import os
import statistics
import time
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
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
    page = browser.new_page(viewport={"width": 640, "height": 360})
    profile = os.getenv("PROFILE")
    if profile:
        page.add_init_script("""
          window.work = [0,0,0];
          const api = WebGL2RenderingContext.prototype;
          for (const name of ["drawArrays","drawElements","drawArraysInstanced","drawElementsInstanced"]) {
            const draw = api[name];
            api[name] = function(...args) {
              const copies = name.endsWith("Instanced") ? args.at(-1) : 1;
              const vertices = args[name.startsWith("drawElements") ? 1 : 2];
              work[0]++;
              if (args[0] === this.TRIANGLES) work[1] += copies*vertices/3;
              if (name.endsWith("Instanced")) work[2]++;
              return draw.apply(this,args);
            };
          }
        """)
    start = time.monotonic()
    with page.expect_console_message(
        predicate=lambda m: "City ready" in m.text, timeout=90000
    ):
        page.goto(f"http://127.0.0.1:{server.server_port}/")
    print("ready s", time.monotonic() - start, flush=True)
    page.locator("canvas").focus()
    for key in ["2", "4"]:
        page.keyboard.press(key)
        if profile:
            print(
                key,
                "calls, triangles, instanced calls",
                page.evaluate("""async () => {
                for(let i=0;i<4;i++) await new Promise(requestAnimationFrame);
                work.fill(0);
                await new Promise(requestAnimationFrame);
                return work;
            }"""),
                flush=True,
            )
            continue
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
    browser.close()
server.shutdown()
