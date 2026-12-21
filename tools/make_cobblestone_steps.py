"""Generate a clearly-labelled provisional cobblestone footstep cue.

This is an original procedural placeholder, not a historical field recording.
It uses short low-frequency shoe impacts plus high-frequency stone scatter.
"""
from pathlib import Path
import math
import random
import struct
import wave

RATE = 48000
DURATION = 3.2
OUT = Path("docs/research/strelka-nevsky/sources/cobblestone-steps-provisional.wav")

random.seed(1913)
samples = [0.0] * int(RATE * DURATION)
for t in (0.18, 0.58, 0.98, 1.39, 1.80, 2.21, 2.62, 3.03):
    start = int(t * RATE)
    length = int(.18 * RATE)
    for i in range(length):
        x = i / RATE
        env = math.exp(-20.0 * x)
        heel = math.sin(2 * math.pi * (105 - 55 * x / .18) * x) * .34 * env
        stone = (random.random() * 2 - 1) * .11 * math.exp(-35 * x)
        samples[start + i] += heel + stone
        if i + start >= len(samples) - 1:
            break

OUT.parent.mkdir(parents=True, exist_ok=True)
with wave.open(str(OUT), "wb") as f:
    f.setnchannels(1)
    f.setsampwidth(2)
    f.setframerate(RATE)
    f.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32767)) for s in samples))
print(OUT)
