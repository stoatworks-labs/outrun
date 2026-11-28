# outrun — orientation for another LLM (or a newcomer)

**What it is:** neon synthwave strokes as **one** FFGL 2.1 effect plugin for
Resolume Arena/Avenue, with two algorithms behind one dropdown. **Engine A
(Trace)** finds the clip's outlines and draws them as neon tubes that can
break away from the real geometry; **Engine B (Paths)** generates neon
geometry — the perspective grid with the striped sun is the flagship. C++17 +
GLSL 4.10, CMake, universal macOS `.bundle` and a Windows `.dll`. Public,
MIT, `github.com/stoatworks-labs/outrun`.

`CLAUDE.md` is the command reference — build, install, verify. This file is
the *why*: read it before touching the stroke field, the breakaway warps, or
the path library.

Family notes: the edge pipeline (copy/edge/stabilise), the glow, the palette
scheme and the harness shape are lifted from **tinsel**; the twin-plugin
structure, the Sync recovery and the audio smoothing from **orrery** and
**downpour**. Where those repos document a trap, it applies here too.

---

## The one idea

**Every stroke producer answers the same two questions about one pixel: how
much tube is here, and where along the stroke is it.**

That pair — `strokeField()` returning (mass, along-coordinate) — is the whole
interface between "what the strokes trace" and "what a neon tube looks like".
Engine A answers it from the stabilised edge mask; Engine B from a distance
function; the switch is one uniform branch, and everything downstream —
breakaway, palettes, clip colour, the white-hot core, the glow — is one
shared piece of shader text that cannot diverge between the engines, because
there is only one of it.

Three design rules fall out, and each is load-bearing:

- **A tube is measured in pixels, via the field's own screen-space
  gradient.** `|d| / |∇d|` is the first-order distance in pixels whatever
  units `d` arrives in — so a path function only needs a continuous field
  whose zero set is the stroke, mixed units across a `min()` are fine, and a
  perspective grid line thins toward the horizon without any per-path effort.
  This is tinsel's lamps-per-pixel division, applied to a distance.
- **Breakaway warps where the field is *sampled*, never what it is.** Echo
  re-samples shrunk toward the centroid; Angular bends the sampling angle;
  Scan/Flow displace it; Rays march it. No feedback, no contour tracing, no
  state — the same frame at the same phase is the same picture, which is what
  makes any frame renderable on its own and the whole thing testable.
- **The phase is the only clock the shader sees.** Free integrates it (Speed
  changes what happens next, never rescales history); Beat and Bar recover an
  absolute bar number from the host transport (`within + round(estimate −
  within)` — orrery's recovery); Manual hands the Phase slider the wheel.

### What is deliberately NOT mirrored

The path distance functions and the breakaway warps exist **only in GLSL**.
Orrery's precedent: a CPU mirror of per-pixel maths is a second
implementation bought to restate the shader, and it would be tested against
itself. What the harness proves instead is that every path and every break
mode is *alive and distinct* (`--paths`/`--breaks` contact sheets with
assertions) and that no control is dead (`tools/sweep.py`). The one mirrored
piece is the palette lookup — `--palettes` compares the exact GLSL text the
stroke pass runs against the C++ bake, via a probe assembled around the same
string.

---

## The traps

Ordered by how much time they will cost you.

**The finite-difference gradient lies past Nyquist.** `dFdx` of a triangle
wave sampled at more than ~half a cell per pixel is noise, and `|d| / noise`
renders as a band of speckle exactly where the eye expects the horizon bloom.
The fix is not anti-aliasing: infinitely many lines per pixel IS solid, so
the grid and the tunnel **drive their distance to zero** as cells go
subpixel (`cellsPerPixel` in `pathGrid`/`pathRings`). Any new path with a
repeating lattice needs the same merge, and the analytic cells-per-pixel to
drive it — which is why `PictureSize` is a uniform.

**A continuous tube exposes blur ghosting that dots hide.** The glow is
separable Gaussians run in widening pairs, and a pair only reads as smooth
falloff while the accumulated blur underneath covers the gaps between its
five taps. Tinsel ships two pairs at 1.8×; on continuous strokes that ratio
puts a coherent ghost line parallel to every tube. Outrun runs three pairs at
1.55× for exactly this reason — do not "optimise" it back down without
looking at a long straight stroke at high Glow Size.

**A discontinuity in a path draws a seam.** Width comes from `|d|/|∇d|`, so
anywhere `d` jumps the derivative spikes, `dPx ≈ 0`, and a bright line appears
the full length of the jump. Up to 1.0.7 that seam was the only thing drawing
the skyline's building walls, as a faint line a pixel or two wide. From 1.0.8
the front row's walls are measured as true distance from the neighbouring
buildings' hashed heights, so they are strokes like the roofs, and the
mountains are hidden wherever a building stands (`mtnY < yC`). Make a path
discontinuous on purpose or not at all.

The same width estimate has a fault that is not fixed: `d` is an absolute
distance, so its gradient folds to zero on the centreline, and a dead-straight
stroke that lands exactly between two pixel rows (a skyline roof) gets a dark
line down its middle. The user guide names it under "If it looks wrong".

**Lissajous is chords the CPU places, and the web demo has to fit them.**
`SolveLissajous` (Paths.cpp) starts from 16 even chords and keeps splitting
the chord with the worst sag at its worst probe until there are 120, then
gives each run of 8 a bounding circle so the shader can skip runs that can't
be nearest. The shader reads them as `Curve[121]` and `CurveGroups[15]`
uniforms; 136 vectors is inside WebGL2's guaranteed 224, which is why it's
not more. `web/public/app.js` carries a line-for-line copy of the solver.
Newton refinement onto the true curve was tried and drew spurs where passes
cross close; curvature-weighted spacing was tried and left 80-pixel sags at
hairpins. `outruntest --curve` is what caught both.

**Keep the phase in double and wrap it before the GPU.** Arena 7.29's clock
on macOS is about 90,000 s a minute after launch. The phase is wrapped at
10,000 cycles; the Lissajous turn is wrapped at 4 cycles on the CPU. A float
phase at that size steps in 1/64ths, and `outruntest --late` fails on it.

**Arena's monitor snapshot ignores alpha.** `GET /composition/monitors/1/
snapshot.jpg` showed a picture at 30% layer opacity and at 100% with the same
mean. So a preset over a transparent background (Alpha Line) shows its
un-premultiplied colour there, faint glow as white. That was misread once as
the plugin writing rgb above alpha; it isn't a plugin bug. The white-hot core
does write rgb up to 1.8× alpha, on purpose: the glow is additive light.

**`ScopedFBOBinding` does not restore the viewport** (SDK b1afaf9). The host
viewport is captured at the top of `Render()` and restored before the
composite; without it the composite inherits the quarter-size glow viewport
and the plugin renders into a corner — which in most viewers reads as "blown
out to white with a small picture bottom-left", not as a viewport bug.

**Every `ffglex::Scoped*` binding clears to 0 on scope exit — it does not
restore.** So every `PassBuffer::Ensure()` happens before anything binds a
texture: `FFGLFBO::Initialise` sizes its colour texture under a scoped
binding, and allocating mid-chain silently unbinds the input texture. The
symptom is the dangerous part: correct on every frame except the one that
allocates. The same reasoning is why `setStrokeUniformsAndDraw()` is called
*inside* the effect's texture-binding scope.

**`layout` is a GLSL keyword.** So are `flat`, `active`, `filter`, `input`,
`output`, `sample`, `common`. The stroke shader is assembled from strings, so
the "syntax error, line N" a reserved word produces points into a file that
does not exist. The trace uniform is `Trace` and its local is `wiring`.

**A ranged parameter cannot have a ranged default.** `SetParamInfo` clamps an
`FF_TYPE_STANDARD` default into 0..1 *before* `SetParamRange` could widen it,
so every host parameter is 0..1 and every conversion lives in `Controls.cpp`.
Option parameters are the exception: they hold the element value.

**`SetParamGroup` collapses runs of consecutive same-group ids.** The id
order in `Controls.h` is therefore load-bearing: reorder it, or insert a
parameter mid-enum, and a group silently splits in two (and every saved
composition renumbers). Append only.

**The plugin registers itself from a file-scope constructor.** `outrun_core`
is an OBJECT library and the `CFFGLPluginInfo` lives in `PluginEntry.cpp`,
listed only in the MODULE target. A STATIC core drops the registration TU
and ships a bundle that loads, exports `plugMain`, and contains no plugins.
Verify with `nm -gU … | grep _plugMain` *and* a host load.

**Randomness must be integer.** `fract(sin(x)·43758…)` is the driver's
answer, so two GPUs disagree about which building is tall and which scanline
jumps. The shader carries a PCG mix (`HashInt`); the C++ side uses
`Hash.h`'s `lowbias32`. Neither may be replaced by anything transcendental.

**The harness needs the synthetic transport, all three parts.** `driveClock`
advances `SetTime`, `SetBeatInfo` (120 BPM 4/4 from zero) and a fixed
synthetic spectrum together. Drop any one and something measurably does
nothing offline: no time → Speed dead; no beat → Beat/Bar step once a bar;
no spectrum → both Audio knobs dead — and `sweep.py` will duly report it.

**The sweep's awkward values are load-bearing.** 0, 0.5, 1 lands periodic
patterns on pixel-identical frames and reports a working slider dead; 0.137
and 0.611 are not rational multiples of anything swept. The CONTEXT table is
the other half: most parameters are *supposed* to do nothing by default
(Break Amount in mode None, swatches under a baked palette, Stability on a
still frame), and each entry states what has to be true before the control
can act. Add a parameter, add its context, or the sweep fails honestly.

---

## Shape of the code

    source/Outrun.{h,cpp}    the one plugin class: parameters, buffers, passes.
    source/Shaders.{h,cpp}   all GLSL. Both engines in one stroke shader,
                             switched by the Engine uniform.
    source/Controls.{h,cpp}  0..1 host parameters to physical units; the enums.
    source/Palette.{h,cpp}   16 palettes as gradient stops; bakes the table.
    source/Paths.{h,cpp}     the Path enum and names, and SolveLissajous,
                             the chord layout the shader reads as uniforms.
                             The rest of the path maths is in GLSL.
    source/Presets.h         16 factory presets, plain data, host-agnostic:
                             8 curated around Engine B and the neon sign, then
                             an Engine A bank covering the traces, break modes,
                             colour modes and backgrounds those never reach.
    source/PassBuffer.*      FFGLFBO with tinsel's leak fix, three samplings.
    source/PluginEntry.cpp   the registration. See traps.
    source/Diag.*            a log file, for the shader that will not compile.
    source/ArenaPresets.*    writes presets/arena/ into Resolume's Presets
                             folder on first load. Vendored: see below.
    presets/                 Resolume's own preset menu. See below.
    tools/outruntest/        the offline harness (drives the real classes).
    tools/sweep.py           no control is silently dead, both engines.
    tools/arena_presets_table.py  presets/arena.json from Presets.h.
    tools/verify.sh          all of it.

Pass chain: copy → edge → stabilise → **stroke** → glow×6 → composite (the
first three and the glow/composite are tinsel's, lifted). Edge and stabilise
run only under Engine A; the copy always runs — Engine B backgrounds and
colours from it — and every buffer is allocated regardless of engine so a
mid-show engine switch never allocates mid-chain. The stabilise buffer's
`.gba` carries (x·mask, y·mask, mask), so the artwork centroid is one
`textureLod` off the top of its mip chain. `historyValid` resets when the
engine changes, or A would blend against a mask B left to rot.

## Arena presets

Resolume's own preset menu, separate from the Preset control and added in
1.0.8. `presets/arena.json` is generated from `source/Presets.h` by
`tools/arena_presets_table.py`, so the sixteen factory rows are the same in
both places and each Arena preset also sets the plugin's Preset choice to its
name. Four more, one per path no factory row uses (Hex, Lissajous, Skyline,
Star), live in `presets/arena-extra.json`; a control an extra doesn't name is
written at its default. The XML under `presets/arena/` is built from both by
the stoatworks-backend `resolume-presets` kit (`arena_presets.py build .`),
compiled in by `cmake/ArenaPresets.cmake`, and written into Resolume's Presets
folder by `source/ArenaPresets.cpp` from the constructor. Those two files are
vendored from the kit: change them there and `sync.sh`, never here.

Presets leave alone what Presets.h leaves alone (the edge detector, Phase,
Mix), plus Arena's Opacity and the Audio routing. Sync and Speed are part of a
look, as on the Preset control. After changing either JSON file:
`tools/arena_presets_table.py`, then `arena_presets.py build .`; `verify.sh`
checks both are current (set `ARENA_PRESETS_KIT` to the kit's path). In a
running Arena, `arena_presets.py check .` proves every preset is listed and
recalls exactly.

## Notes

`docs/NOTES.md` carries this repo's working notes — current status, decisions
already made, and the traps that have actually bitten. Read it before changing
anything non-obvious. Cross-cutting fleet knowledge lives in
[fleet-notes](https://github.com/stoatworks-labs/fleet-notes).
