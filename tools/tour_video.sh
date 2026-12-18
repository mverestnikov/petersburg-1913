#!/usr/bin/env bash
# Assemble unaltered WebGL frames with location captions, after camera_tour.py.
set -euo pipefail
cd "$(dirname "$0")/.."
scenes=(start canal garden yard arch portico)
titles=("Невский проспект" "Екатерининский канал" "Сквер" "Двор" "Под сводом" "Казанский собор")
inputs=()
filters=""
clips=""
for i in "${!scenes[@]}"; do
  test -s "build/frames/${scenes[i]}-13.jpg"
  inputs+=(-framerate 15/2 -i "build/frames/${scenes[i]}-%02d.jpg")
  filters+="[$i:v]drawtext=font=DejaVuSans:text='${titles[i]}':fontsize=16:fontcolor=0xf6d29a:box=1:boxcolor=0x101b2c@0.85:boxborderw=9:x=w-tw-24:y=22[v$i];"
  clips+="[v$i]"
done
ffmpeg -loglevel error -y "${inputs[@]}" -filter_complex "${filters}${clips}concat=n=6:v=1:a=0,fps=30,format=yuv420p[out]" -map '[out]' -c:v libx264 -crf 17 -movflags +faststart docs/camera/walk.mp4
