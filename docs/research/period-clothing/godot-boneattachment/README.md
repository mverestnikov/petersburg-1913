# Godot BoneAttachment3D probe

This is an isolated test of footwear attachment, separate from the game scenes
and separate from Blender-to-GLB boot skinning. `probe.gd` instances the stable
pelvis-only clothing GLB, discovers `foot_l`/`foot_r` with `Skeleton3D`, creates
two `BoneAttachment3D` nodes, adds closed dark footwear made from a rounded
`SphereMesh` toe plus a separate `CylinderMesh` shaft with a small overlap, and
samples attachment positions at rest and at 0.583333 s of `Walk`.

The probe is diagnostic only; it does not modify the game or claim final boot
art. Run with:

```sh
godot --headless --path docs/research/period-clothing/godot-boneattachment --script res://probe.gd
```
