#!/usr/bin/env bash
set -eu
repo_dir="$(cd "$(dirname "$0")/.." && pwd)"
if [ "$#" -gt 0 ]; then
  out_dir="$1"
  if [ -e "$out_dir" ] && [ "$(find "$out_dir" -mindepth 1 -print -quit 2>/dev/null)" ]; then
    echo "refusing to write into non-empty directory: $out_dir" >&2
    exit 2
  fi
  mkdir -p "$out_dir"
else
  out_dir="$(mktemp -d "${TMPDIR:-/tmp}/petersburg-audit-round2.XXXXXX")"
fi
cp "$repo_dir/docs/research/strelka-nevsky/sources/audit-round2/horse.glb" "$out_dir/horse.glb"
cp "$repo_dir/docs/research/strelka-nevsky/sources/audit-round2/carriage.glb" "$out_dir/carriage.glb"
cp "$repo_dir/docs/research/strelka-nevsky/sources/audit-round2/audit_round2_carriage.gd" "$out_dir/audit_round2_carriage.gd"
cat > "$out_dir/project.godot" <<'EOF'
[application]
config/name="Petersburg audit round2 carriage"
run/main_scene="res://audit_round2_carriage.tscn"
[display]
window/size/viewport_width=960
window/size/viewport_height=540
[rendering]
renderer/rendering_method="gl_compatibility"
EOF
cat > "$out_dir/audit_round2_carriage.tscn" <<'EOF'
[gd_scene load_steps=2 format=3]
[ext_resource path="res://audit_round2_carriage.gd" type="Script" id="1"]
[node name="AuditRound2Carriage" type="Node3D"]
script = ExtResource("1")
EOF
echo "built $out_dir"
godot_data="${TMPDIR:-/tmp}/petersburg-audit-godot-data"
mkdir -p "$godot_data"
XDG_DATA_HOME="$godot_data" godot --headless --path "$out_dir" --editor --quit >/dev/null
XDG_DATA_HOME="$godot_data" godot --headless --path "$out_dir" --audio-driver Dummy --quit-after 2
