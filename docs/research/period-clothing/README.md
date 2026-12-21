# Period clothing probe

This directory contains a checked, provisional long-skirt asset fitted to the
female rig in `game/assets/citizens/2.glb` on main
(`e980c2c0b65bfe53e2c10a4c2f97f54aed9328bb`). It is an original controlled
fit of the supplied MakeHuman clothing mesh, not a historically validated
1913 garment.

## Deliverables

- `female-long-skirt-rigged.glb` — body, armature, skirt and the exported Idle/Walk animations.
- `frames/front-01.png`, `frames/side-01.png` — early walk phase.
- `frames/front-15.png`, `frames/side-15.png` — later walk phase.

The GLB SHA-256 is
`c9445bbfb0bcb961ddc42cef27b83a84e632ec136b7316e803f1732875ebc9f0`.
The source archive was fetched from `docs/strelka-nevsky-handoff` at the
requested path; archive SHA-256:
`71b55c83fa049797045e61ce2f56b3510135b8ad6b7d86268e96bf55786b443e`.
Attribution: MakeHuman Skirts 01, contributor MRT (Margaret Toigo), CC0;
[source/asset attribution](https://github.com/ffunch/vrm-avatar-maker/blob/1435345c66da7520e7a3b6cbae2c09bb1766c98/ASSETS.md).

## Checks performed

- Blender 4.3.2 imported `skirt_full_long.obj` from that archive, fitted it to
  the existing armature, and exported the skinned GLB with two animation clips.
  Manual ring weights distribute motion over pelvis, thighs and calves; the
  exporter retained the four strongest influences.
- Godot 4.7.2 headless imported the GLB successfully. The imported scene
  contains `LongSkirt_Rigged`, `Skeleton3D`, `AnimationPlayer`, and `Walk`
  (1.1666666 seconds). The probe played `Walk` and sampled it at 0.5833333 s.
- Four Blender renders cover front/side views at two walk phases. Visual and
  vertex-proximity inspection found no obvious skirt/body penetration in these
  samples; this is not a cloth-collision proof.

## Limitations

The duplicate `Icosphere` debug mesh from the imported source GLB was identified
as an unparented 42-vertex object and excluded from the final export. The final
GLB contains only the armature, `Tailored`, and `LongSkirt_Rigged` meshes.
The asset remains a technical fitting prototype: no cloth simulation,
no full self-collision test, and no claim of historical or tailoring accuracy.
