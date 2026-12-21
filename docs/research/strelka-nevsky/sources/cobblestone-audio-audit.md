# Cobblestone audio audit

## Field-recording candidate

[Julius Galla — footsteps on sidewalk - actions](https://freesound.org/people/julius_galla/sounds/421645/)
is the strongest real recording found. The page describes Foley recorded for a
movie production, tags it `cobblestone`, `sidewalk`, `stone`, `feet`, and
`walking`, and reports 26.956 s, stereo WAV, 48 kHz, 16-bit. The license is
CC BY 4.0 and requires credit. The page's download control requires Freesound
login, so no file was downloaded and no mirror was used. It is not added to the
public Git tree.

## Other checked sources

- [Pixabay cobblestone search](https://pixabay.com/sound-effects/search/cobblestone/):
  results include field recordings, traffic, horses and carts, but the search
  page does not provide a verified standalone redistribution license for one
  selected file. No file was copied into the repository.
- [SFXMint armor footsteps on cobblestone](https://sfxmint.com/sounds/armor-footsteps-08):
  explicitly says AI-generated and its direct MP3 returned HTTP 403. It is not
  a suitable ordinary pedestrian field recording.
- [SoundSpool footsteps on stone](https://soundspool.com/sounds/footsteps-on-stone-variations):
  the page mirrors a CC0 Freesound entry, but it is a mirror and therefore was
  not downloaded under the no-workaround rule.

## Current file and isolated test

`cobblestone-steps-provisional.wav` remains an original procedural placeholder,
not a field recording. In a temporary Godot 4.7.2 scene, the step dispatcher was
run with `grass` and `cobblestone` surfaces:

```text
PASS non-cobblestone does not trigger audio
PASS cobblestone step triggers audio=true
STEP_AUDIO_PLAYING=true position=0.0933333337307
COBBLE_STEP_PROBE_PASS
```

The main scene, water, bell and plaza ambience were not changed.
