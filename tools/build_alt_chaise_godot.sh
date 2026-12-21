#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
godot --version | grep -F "$(cat "$root/.godot-version").stable"
out="$(mktemp -d "${TMPDIR:-/tmp}/petersburg-chaise.XXXXXX")"
echo "Godot project: $out"
cp "$root/docs/research/strelka-nevsky/sources/audit-round2/horse.glb" "$out/"
cp "$root/docs/research/chaise/alt_chaise.gd"{,.uid} "$out/"
cat > "$out/project.godot" <<'GODOT'
config_version=5
[application]
config/name="Petersburg chaise"
run/main_scene="res://main.tscn"
[rendering]
renderer/rendering_method="gl_compatibility"
GODOT
cat > "$out/main.tscn" <<'SCENE'
[gd_scene load_steps=2 format=3]
[ext_resource path="res://alt_chaise.gd" type="Script" id="1"]
[node name="Chaise" type="Node3D"]
script = ExtResource("1")
SCENE
export XDG_DATA_HOME="$out/.data" XDG_CONFIG_HOME="$out/.config" XDG_CACHE_HOME="$out/.cache"
if ! godot --headless --path "$out" --import > "$out/import.log" 2>&1; then
  cat "$out/import.log" >&2
  exit 1
fi
godot --headless --path "$out" --quit-after 3 2>&1 | tee "$out/check.log"
grep -q '^PASS chaise ' "$out/check.log"
