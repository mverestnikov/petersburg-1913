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

The visual capture now uses the stable pelvis-only GLB with only the lower skirt
rings extended downward; the waist and upper ring are unchanged. Full-body
captures contain no diagnostic boot cylinders. The skirt material is muted
blue-gray with high roughness, and ambient/directional light is reduced so seams
and lower-leg defects remain visible.

The narrow GitHub Actions workflow `.github/workflows/period-clothing-visual.yml`
is prepared to run this capture under `xvfb-run`, Mesa software rendering and
the repository's Godot version. The local environment has no X11/Wayland
display (`X11 Display is not available`, `Can't connect to a Wayland display`),
so local visual capture was not claimed; only a completed Actions run can close
that verification.
