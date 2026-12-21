# Godot BoneAttachment3D probe

This is an isolated test of footwear attachment, separate from the game scenes
and separate from Blender-to-GLB boot skinning. `probe.gd` instances the stable
pelvis-only clothing GLB, discovers `foot_l`/`foot_r` with `Skeleton3D`, creates
four `BoneAttachment3D` nodes: rounded `SphereMesh` toes on `foot_l`/`foot_r`
and separate `CylinderMesh` shafts on `calf_l`/`calf_r`, with a small overlap,
samples attachment positions at rest and at 0.583333 s of `Walk`.

The probe is diagnostic only; it does not modify the game or claim final boot
art. Run with:

```sh
godot --headless --path docs/research/period-clothing/godot-boneattachment --script res://probe.gd
```

The environment has Chromium and Playwright but no `Xvfb`; this run therefore
uses Godot headless and records transforms, not visual screenshots. Browser or
Compatibility screenshots remain an open verification step.
