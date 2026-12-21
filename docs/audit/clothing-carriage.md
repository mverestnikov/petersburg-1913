# Audit continuation: clothing and carriage

Branch: `audit/clothing-carriage`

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

No Quaternius horse or downloadable carriage file exists in this checkout.
The only horse asset is `game/assets/library/shop/horse_statue_01`, a static
Polyhaven statue with no skeleton or animation. `game/assets/nevsky/car.glb`
is the existing procedural tram, not a carriage. Therefore a combined horse +
carriage Godot scene, harness geometry, wheel motion, foot contact, and a
rendered frame cannot honestly be claimed as completed.

No external download was performed: without a verified source file in the
environment, there is no SHA, format inspection, or license payload to record.

## Scope and remaining blocker

No main scene, district, or existing PR was changed. The clothing result is
verified and reusable from the existing assets. The carriage experiment is
blocked at the first required input: a legal, downloadable animated horse and
carriage mesh. The static horse statue cannot be substituted for that test.
