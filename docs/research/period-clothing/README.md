# Period clothing probe

This directory contains a checked, provisional long-skirt asset fitted to the
female rig in `game/assets/citizens/2.glb` on main
(`e980c2c0b65bfe53e2c10a4c2f97f54aed9328bb`). It is an original controlled
mesh, not a historically validated 1913 garment.

## Deliverables

- `female-long-skirt-rigged.glb` — body, armature, skirt and the exported Idle/Walk animations.
- `frames/front-01.png`, `frames/side-01.png` — early walk phase.
- `frames/front-15.png`, `frames/side-15.png` — later walk phase.

The GLB SHA-256 is `a3001e2b745be3bb7ca53bdca65b2615d2bc607373181c239878f1ca1f065c56`.

## Checks performed

- Blender 4.3.2 exported the skinned GLB with the existing armature and two
  animation clips. The skirt has manual ring weights distributed over pelvis,
  thighs and calves; the exporter retained the four strongest influences.
- Godot 4.7.2 headless imported the GLB successfully. The imported scene
  contains `LongSkirt_Rigged`, `Skeleton3D`, `AnimationPlayer`, and `Walk`
  (1.1666666 seconds). The probe played `Walk` and sampled it at 0.5833333 s.
- Four Blender renders cover front/side views at two walk phases. Visual and
  vertex-proximity inspection found no obvious skirt/body penetration in these
  samples; this is not a cloth-collision proof.

## Limitations

The specifically requested `makehuman-dress-skirt-1k.zip` was not present in
the fetched `docs/strelka-nevsky-handoff` history. The available archive was a
double-breasted suit candidate, so it was not misrepresented as a dress source.
The asset therefore remains a technical fitting prototype: no cloth simulation,
no full self-collision test, and no claim of historical or tailoring accuracy.
