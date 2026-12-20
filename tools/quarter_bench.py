"""Measure the shoulder view at the shops with the same portrait canvas on both builds."""
from statistics import median
import sys

from web_game import web_game


with web_game(486, 810, sys.argv[1] if len(sys.argv) > 1 else "build") as (page, url):
    page.add_init_script("""
        window.drawCount = 0;
        const api = WebGL2RenderingContext.prototype;
        for (const key of ["drawArrays", "drawElements", "drawArraysInstanced", "drawElementsInstanced"]) {
            const original = api[key];
            api[key] = function(...args) {
                window.drawCount++;
                return original.apply(this, args);
            };
        }
    """)
    with page.expect_console_message(predicate=lambda m: "District playable" in m.text):
        page.goto(url + "#vo/4/shops")
    page.locator("canvas").focus()
    times, calls = page.evaluate("""async () => {
        const gl = document.querySelector("canvas").getContext("webgl2");
        const pixel = new Uint8Array(4), timestamps = [], counts = [];
        for (let i=0; i<11; i++) {
            window.drawCount = 0;
            await new Promise(requestAnimationFrame);
            gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, pixel);
            timestamps.push(performance.now());
            counts.push(window.drawCount);
        }
        return [timestamps.slice(4).map((t, i) => Math.round(t-timestamps[i+3])), counts.slice(4)];
    }""")
    print("Synchronized interval (ms)", median(times), times)
    print("WebGL draws", median(calls), calls)
