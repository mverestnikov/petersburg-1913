# Audit continuation: clothing and carriage

Branch: `audit/clothing-carriage`

The audit-round2 inputs were fetched from `origin/docs/strelka-nevsky-handoff`
and copied unchanged into this branch. Their recorded SHA-256 values match
`docs/research/strelka-nevsky/sources/audit-round2/SHA256SUMS`.

## Clothing

The existing female character assets are `game/assets/citizens/2.glb` and
`game/assets/citizens/5.glb`. They use the project's Quaternius/CMU pipeline:
65-bone skeleton, shared `Walk`/`Idle` animation library, and the current
female outfit geometry. This is the only clothing asset actually present in
the checkout; no new dress download was introduced.

Verified with:

```sh
XDG_DATA_HOME=/tmp/petersburg-godot-data \
  godot --headless --path game --audio-driver Dummy --script ../tests/walk.gd
```

The test completed with exit code 0. For the two female outfits it reported:

- mean chest-to-hip forward offset: `0.0265036 m`;
- sole bounds: `-0.000903 .. 0.002051 m`;
- swing peaks: `0.097545 m` and `0.116141 m`;
- planted rearward frames: `73` and `71`;
- stopped heel/forefoot error: `0.001329 m`.

This verifies the existing female mesh and animation in Godot, including
ground contact and an idle stop. It does **not** prove that the outfit is a
historically exact 1909–1914 day dress, nor does it add a separate skirt or
cloth simulation. The shader emits a non-fatal dummy-render warning because
the headless renderer cannot process the project's `#define` include path.

## Carriage and horse

The fetched files are now present at:

- `docs/research/strelka-nevsky/sources/audit-round2/horse.glb`
- `docs/research/strelka-nevsky/sources/audit-round2/carriage.glb`
- `docs/research/strelka-nevsky/sources/audit-round2/makehuman-dress-skirt-1k.zip`

The GLB inspection found 1 mesh, 1 skin and 26 animation clips on the horse,
including `Walk`; the carriage has 1 static mesh and no skeleton or clips. The
clothing archive contains the long skirt and camisole/full-skirt OBJ, MHCLO,
MHMAT and texture files. License and source notes are in
`docs/research/strelka-nevsky/audit-round2.md`.

A temporary Godot scene was assembled outside the repository with the fetched
horse and carriage, procedural harness beams, four wheel meshes and a moving
camera. The scene loaded both GLBs after Godot import and the horse `Walk`
clip was selected. A rendered frame could not be produced in this headless
environment: Godot's dummy renderer has no viewport texture, and `--write-movie`
crashed with `Parameter "t" is null`. Therefore no preview frame or video is
claimed as delivered. The source meshes themselves were not modified.

Blender Workbench was then used as a fallback renderer on the exact fetched
GLBs and the extracted long-skirt OBJ. The resulting image is
`docs/research/strelka-nevsky/sources/audit-round2/audit-blender-frame.png`
(SHA-256 `f04411ab3e776ec888a43da87172a10852e5f15411bb435ac988a7f64ea4ada5`).
It is a real render of the local files plus explicit harness beams and wheel
proxies. The horse is not visible in the chosen camera framing, so this is
evidence of file loading only, not visual acceptance of the composition or
the harness fit.

No external download or login was performed. The fetched files are the
authoritative branch inputs; their SHA values are recorded in the source
catalogue.

## Scope and remaining blocker

No main scene, district, or existing PR was changed. The clothing result and
the horse/carriage file structure are verified. Remaining blockers are the
historical fit of the clothing, actual skinned dressing of the current female
character, and visual frame capture in a renderer with a working viewport.

## Blender evaluated-bounds diagnostic

`tools/render_audit_round2_blender.py` now evaluates the horse through the
Blender dependency graph and calls `to_mesh()` on the evaluated objects before
measuring world-space vertices. The measured source bounds were
`(-0.9511,-3.4725,-1.0)` to `(0.9511,2.2324,4.7508)`, height `5.7508`.
The render-only copy was normalized to height `1.6 m` and its bottom moved to
`z=0`; the measured post-normalization bounds were
`(-0.264607,-0.966132,0)` to `(0.264607,0.621120,1.600000)`.

The resulting factual Blender frames are `audit-evaluated-01.png` and
`audit-evaluated-15.png` (SHA-256 values are recorded by the commit). They are
renders from the actual evaluated GLB mesh, not generated illustrations. The
Blender scene is now Z-up and side-on: the floor is XY at `z=0`, and the
measured carriage body bottom is raised to wheel-hub height `z=0.30`. The
source carriage is upright and already contains its real wheel geometry; no
proxy cylinders are overlaid.
kept upright and rotated only to align its long axis with the horse, and one
The horse faces +X and is ahead of the carriage, whose coupling is behind the
horse. The two shafts are parented to the moving rig and extend from the
carriage toward the horse. The camera is framed from the
combined world-space AABB. Both inspected frames visibly contain the horse,
carriage, real wheels, harness beams and level floor; frame 15 also shows the
Walk pose phase. The source mesh has no separate wheel objects or wheel
animation, so this does not claim independent rolling animation.

The imported `AnimalArmature|Walk_AnimalArmature` action is assigned to the
actual armature. The measured translation of `FrontLowerLeg.L` between frames
1 and 15 is `0.002774 m`, confirming a pose change rather than only moving the
container.

The isolated Godot builder was rerun after the same direction fix. It places
the horse at `x=1.35`, the carriage at `x=-1.35`, uses the source wheels
without overlays, and moves the shared rig along `+X`. The headless run still
emits the environment's pre-existing read-only Godot config-cache warnings,
but completes without a scene or script failure.

The carriage mesh has `19,459` vertices and `19,110` polygons, but a raw
topological connected-component pass yields `1,905` components rather than
four clean wheel components. The wheel rims/spokes are therefore not safely
separable by a semantic component operation from this source mesh; they remain
static, and no rolling animation is claimed. The Blender continuation uses a
silver pair aligned to the measured ends of the source shafts and reaches the
horse chest. Side and three-quarter AABB frames were rendered for both phases.

For each side the measured continuation endpoints are `A=(-0.49, ±0.17,
0.47)` at the source shaft tip and `B=(0.34, ±0.17, 0.82)` at the outer
shoulder/harness point. The curve is built from A through a shallow midpoint
bow to B; its endpoint checks are exact (`distance(A,A)=0`,
`distance(B,B)=0`), and the dark leather collar is centered at B. Clean
side and three-quarter renders without the diagnostic AABB are included in
the same audit-round2 directory.

An isolated wheel-extraction experiment is recorded in
`tools/audit_wheel_isolation.py`. Spatial windows found all four visible wheel
disks (1,595 / 1,595 / 1,473 / 1,473 vertices), but the windows touched
121–126 topological components each and those components leaked 675–1,379
vertices outside the corresponding wheel window. The full mesh has 1,905
connected components. This is not a safe wheel-only split: rotating the
selected vertices would cut or rotate body/decorative geometry. The source
GLB is therefore left unchanged and the prototype continues to document
static wheels rather than claiming a false wheel animation.

An isolated alternative is available in `tools/render_alt_open_chaise.py`.
It is an authored lightweight two-wheel open-chaise test prototype, not a
historically authenticated asset. It reuses the normalized horse and Walk
action, uses independent torus rims, hubs and eight spokes per wheel, and
rotates each wheel hub around the Y axle from `traveled / 0.43`. The contact
check is `wheel_radius=0.43`, `contact_z=0.43`, axle axis `Y`; the two rendered
phases show the spoke pattern changing while the wheel remains upright. The
working Mint/carriage prototype is untouched.

The alternative now has a reproducible Godot runner:
`tools/build_alt_chaise_godot.sh` builds an isolated project with
`alt_chaise.gd` and the same `horse.glb`, then imports and runs it headlessly.
The run completed after the GLB import step; the environment still prints its
known read-only Godot config/cache warnings. The body is intentionally simple:
floor, seat with back, side rails/shafts and two separate wheel assemblies,
without decorative noise. The Blender camera AABB includes both travelled
phases with margin, so neither horse nor wheel is cropped.

The Godot runner now rotates the wheel hubs on local Z and logs `basis.z` as
`(0,0,1)` at both phase 1 and phase 15, so the wheel is not tilted. It also
computes world-space minima for the wheel meshes and horse mesh without moving
the horse per frame. The surface-vertex diagnostic reports
`horse_min_y=-0.00312` at both phases, while wheel surface minima are
`0.000174` and `0.000240`; across 24 phases the worst wheel minimum is
`0.000000` at phase 0. The runner fails if `abs(minY)>0.005 m`. The wheel now
uses `outer_radius=WHEEL_RADIUS=0.43`, with shorter spokes inside the rim. The
horse value is bind-mesh data, not a skinned Walk-foot contact measurement.
The exact log is stored in `alt-chaise-godot-check.txt`; the working prototype
is untouched.
