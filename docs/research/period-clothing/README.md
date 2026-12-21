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
`aac4a85b960f20f1df3ae439eb374fec1f07345ea8546ac6373ee423b114bfd9`.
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
as an unparented 42-vertex object and excluded from the final export. A second
render audit identified the broad legacy skirt as a separate connected component
inside `Tailored`; that component was removed while torso, legs and shoes were
retained. The top ring was then raised and centered on the pelvis rather than
matched only by overall AABB. The final GLB contains one visible skirt mesh,
`LongSkirt_Rigged`, plus a pelvis-weighted high-waist belt overlapping the
blouse hem and the retained body geometry. Remaining broad fabric fragments
below the knees were removed by a narrow radial/height filter; legs were kept.
The asset remains a technical fitting prototype: no cloth simulation,
no full self-collision test, and no claim of historical or tailoring accuracy.

Control comparison: the `c40ac98` baseline was re-exported with the skirt and
waist cylinder vertex groups replaced by a single 100% `pelvis` group. This
removed the side/back drift seen in `df564fb`; Godot still imports and plays
`Walk` at 0.5833 s. The remaining lower-leg raggedness is retained from the
earlier Tailored cleanup and is not claimed as visually accepted.

Bone-parent boot diagnostic: separate calf/foot objects were created with applied scale and explicit bone parenting, then exported and re-imported through Blender GLB. The local Blender bind was stable, but the exported GLB applied an incorrect scale/offset to the boot shaft and toe. This variant was rejected and is not included; the committed asset remains the stable pelvis-only control.

Comparison of the alternative female source `game/assets/citizens/5.glb` did not
provide a cleaner lower body: both `2.glb` and `5.glb` import the same-shaped
`Tailored` mesh and the same unparented 42-vertex `Icosphere`; their Tailored
world height bounds are 1.824 and 1.810 respectively. No transfer to `5.glb`
was committed because it was not an evidenced improvement.
