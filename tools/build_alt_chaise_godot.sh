#!/usr/bin/env bash
set -eu
repo_dir="$(cd "$(dirname "$0")/.." && pwd)"
if [ "$#" -gt 0 ]; then out_dir="$1"; else out_dir="$(mktemp -d /tmp/petersburg-alt-chaise.XXXXXX)"; fi
if [ -e "$out_dir" ] && [ "$(find "$out_dir" -mindepth 1 -print -quit 2>/dev/null)" ]; then echo "refusing non-empty output: $out_dir" >&2; exit 2; fi
mkdir -p "$out_dir"
cp "$repo_dir/docs/research/strelka-nevsky/sources/audit-round2/horse.glb" "$out_dir/horse.glb"
cp "$repo_dir/docs/research/strelka-nevsky/sources/audit-round2/alt_chaise.gd" "$out_dir/alt_chaise.gd"
cat > "$out_dir/project.godot" <<'EOF'
[application]
config/name="Petersburg authored chaise audit"
run/main_scene="res://main.tscn"
[rendering]
renderer/rendering_method="gl_compatibility"
EOF
cat > "$out_dir/main.tscn" <<'EOF'
[gd_scene load_steps=2 format=3]
[ext_resource path="res://alt_chaise.gd" type="Script" id="1"]
[node name="AuthoredChaiseAudit" type="Node3D"]
script = ExtResource("1")
EOF
echo "built $out_dir"
godot_data="${TMPDIR:-/tmp}/petersburg-alt-chaise-data"
mkdir -p "$godot_data"
XDG_DATA_HOME="$godot_data" godot --headless --path "$out_dir" --editor --quit >/dev/null
XDG_DATA_HOME="$godot_data" godot --headless --path "$out_dir" --audio-driver Dummy --quit-after 2
