#!/usr/bin/env bash
# Standalone reference street, independent of the OSM file.
set -euo pipefail
cd "$(dirname "$0")/.."
dest="$PWD/build/city/catalogue"
project=$(mktemp -d)
mkdir -p "$dest"
cp city/demo/*.{gd,uid,gdshader,gdshaderinc,tres,tscn,png,import,cfg,godot} "$project/"
sed -i 's|res://main.tscn|res://catalogue.tscn|' "$project/project.godot"
godot --headless --path "$project" --import
godot --headless --path "$project" --export-release Web "$dest/index.html"
