# Notes

Working notes for this repo: status, decisions, and the traps that have actually bitten.
Migrated out of Claude Code's memory on 2026-08-24, so they are written in the first
person and dated by when each thing was learned — that date is usually the useful part.

Cross-cutting notes that are not specific to this repo live in
[fleet-notes](https://github.com/stoatworks-labs/fleet-notes).

*outrun — neon synthwave strokes as ONE FFGL effect plugin with an Engine dropdown (A traces the clip, B generates paths). PUBLIC MIT, verify green*

**outrun** (`~/Projects/outrun`, PUBLIC MIT, `stoatworks-labs/outrun`) — neon
synthwave strokes as **ONE** FFGL effect plugin (`OU01`) with an Engine
dropdown (restructured 2026-08-04 at the user's request from the original
source+effect pair): **Engine A (Trace)** = [tinsel](https://github.com/stoatworks-labs/tinsel/blob/main/docs/NOTES.md) (`tinsel`)'s edge pipeline
into breakaway neon tubes (Echo/Angular/Scan/Flow/Rays); **Engine B (Paths)**
= 8 generators (perspective grid + striped sun flagship, Lissajous, hex,
circuit, skyline, rings, star, FFT waveform). One shader program, Engine as a
uniform branch; edge/stabilise passes run only under A; history resets on
engine change. **v0.1.0 RELEASED 2026-08-04** with all five homes done: GitHub
release (dmg/zips/NSIS), gen-downloads pass, website page + video-plugins
suite + /web-tools entry deployed, YouTube video `x1Qe6OMdTlQ` (rendered via
outruntest --pipe, embeds in README + projects.json), Instagram reel
published, and a **live WebGL2 demo at outrun.stoatworks-labs.com** (web/
in-repo, static-assets Worker; shaders.js follows Shaders.cpp, palette
texture is the harness's own bake). First loaded in real Resolume on
2026-11-28 (below). OFX port remains future work.

**Why:** `NE01` was taken by [nesolume](https://github.com/stoatworks-labs/nesolume/blob/main/docs/NOTES.md) (`nesolume`) so the IDs are `OU01/OU02`.

**How it differs from tinsel:** unquantised stroke field (mass +
along-coordinate contract), width from `|d|/|∇d|` screen-space gradient; only
the palette lookup is CPU-mirrored (`--palettes`); paths/breakaway proven by
contact-sheet assertions + both-variant sweep. Two repo-specific traps beyond
the fleet's, both in AGENTS.md: subpixel lattices must drive distance to zero
past Nyquist (dFdx reads noise → speckle band), and continuous tubes expose
glow-blur tap ghosting that tinsel's dot lamps hide (three 1.55× pairs, not
two 1.8× ones).

**2026-11-28, v1.0.8: first time in Resolume, presets, clock, smoother paths.**
Loaded in Arena 7.29 on the Mac through its REST API, and in Arena 7.27.1 on
win-lab through the plugin-bench gate (`expect/outrun.json` there; every
control is measured under Sync Manual, which holds the picture still).

- *Arena presets.* 16 from Presets.h plus 4 extras (Hex Floor, Lissajous,
  Skyline, Starburst), written on first load. All 20 listed and recalled
  exactly on the CI build, on both machines.
- *Clock.* Arena's Mac clock is ~90,000 s at launch; the float phase stepped in
  1/64ths. Phase now double, wrapped at 10,000 cycles; `outruntest --late`.
- *Chroma* read premultiplied input as colour; it unpremultiplies now, like
  Luma. Arena's effect input is premultiplied (measured with Scopes, 11-28).
- *Lissajous* 48 even chords → 120 placed by worst sag; default sag 10.7 →
  1.4 px at 1080p, max detail 94.8 → 13.4 px. Cost 0.62 → 0.77 ms at 1080p on
  the M4 Max. Rejected: Newton refinement (spurs), curvature spacing (hairpins).
- *Skyline* walls measured, mountains behind buildings.
- *Not fixed:* the dark centre line on a straight stroke exactly between pixel
  rows (abs-distance gradient fold). In the guide's "If it looks wrong".
- *Trap that cost an hour:* Arena's `monitors/1/snapshot.jpg` ignores alpha,
  so Alpha Line's tile showed its glow as white. I "fixed" the composite to
  keep rgb ≤ alpha, the check passed, the tile didn't change, and a layer at
  30% vs 100% opacity proved the snapshot was the cause. Reverted. Judge a
  transparent-background look over a picture, never alone.
