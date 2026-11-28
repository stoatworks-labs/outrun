# outrun user guide

outrun draws **neon synthwave strokes** for [Resolume](https://resolume.com) Arena and Avenue, as
one FFGL effect plugin with an **Engine** dropdown.

- **Engine A — Trace** finds the outlines in whatever is on the layer and draws them as
  continuous glowing neon tubes, then lets them **break away** from the actual geometry.
- **Engine B — Paths** generates neon paths from nothing: the perspective grid with its striped
  sun, tunnel rings, hex lattices, circuit traces, a city skyline over folded mountains, a spinning
  star, a Lissajous figure, or the routed audio as a mirrored oscilloscope trace.

![The perspective grid](grid.png)

> **Before you rely on this:** the palette lookup is mirrored in C++ and checked against the GLSL
> that ships. The path and breakaway maths only exists on the GPU, with no mirror, so it's proven
> another way: contact sheets render **every** path and **every** break mode and assert that each
> one is live and different from its neighbours, and a control sweep fails if any parameter turns
> out to do nothing.
>
> That's a weaker guarantee than a numerical mirror, and worth knowing about: it establishes that
> each mode does something different from the others, not that any one of them is arithmetically
> correct. Try it on a spare layer before a show.
>
> This codebase was created with AI assistance, directed and reviewed by a human author.

---

## Installing

Drop the bundle (macOS) or the DLL (Windows) into Resolume's plugin folder and restart:

```
~/Documents/Resolume Arena/Extra Effects      (or "Resolume Avenue")
```

The released macOS builds are **Developer ID-signed and notarised**, so they load with no
Gatekeeper step. The Windows builds are unsigned and SmartScreen warns once;
[UNSIGNED.md](UNSIGNED.md) covers that, and a bundle you build yourself.

"Outrun" appears under Effects. **Engine B needs a clip under it**, any clip: a solid black one
works, and the Background modes decide whether that clip shows.

---

## Two engines, one plugin

**Engine** is the first control to set, because it decides what the rest of the parameter list
means.

**Engine A traces the clip.** It's an edge detector feeding a neon tube renderer.

**Engine B generates paths** from nothing at all. The clip underneath is only there because FFGL
wants one.

---

## Engine A: get the outline right first

Everything downstream is lighting an outline, so set the outline before touching anything else,
**and set it while you can see it.** Put the background on **Edges**, which shows the raw mask with
no tubes, no colour and no glow in the way.

| | |
| --- | --- |
| **Detect On** | Which channel counts as an edge. **Luma** for footage; **Alpha** for a logo delivered with transparency, whose alpha channel is already a perfect outline. |
| **Sensitivity** | How strong a boundary has to be to count. |
| **Softness** | How abrupt the threshold is. |
| **Detail** | What *scale* the detector works at. Low finds sensor noise; high finds the shape of a logo and ignores the texture inside it. |
| **Stability** | How long an edge survives a flickery frame. This is the one that makes it usable on video rather than only on stills. |

Then set **Trace**, which decides how colour runs along the outline, and put the background back
where you want it.

---

## Breakaway: the reason the effect exists

**Break Amount at 0 is the faithful outline.** Wind it up and the strokes leave the actual geometry
for a synthetic pattern:

- **echoes** drifting outward from the shape;
- outlines snapped to **45° technical linework**;
- **scanline glitches**;
- a **flow field**;
- **comet rays**.

Because it morphs rather than switches, the useful settings are usually in the middle: recognisably
the logo, but coming apart. **Spread** controls how far the copies go, and there's a per-copy
palette shift so the echoes aren't all one colour.

---

## Engine B: the paths

The perspective grid with the striped sun, tunnel rings, hex lattices, circuit traces, a city
skyline over folded mountains, a spinning star, a Lissajous figure, and **Waveform**, the routed
audio drawn as a mirrored oscilloscope trace.

Each has a size (**Path Size**), a density (**Path Detail**) and a horizon position (**Horizon**).
The Skyline draws its buildings' walls as well as their roofs, with the mountains behind them.
The Lissajous figure puts more of its 120 chords where it bends hardest, so it reads as a curve;
only near the top of Path Detail, where it winds up to nine times round, do corners show.

---

## Stroke and colour

**Width** is the tube's thickness in pixels, so a stroke is the same weight wherever it lands in
the frame. **Core** is how much of the tube saturates to white. That hot centre is most of what
reads as neon rather than as a coloured line.

Colour comes from **sixteen authored synthwave palettes**, from two swatches of your own, or **from
the clip's own colours along its own outline**. That last one is the interesting option on Engine
A, because a logo lights its own edge in its own brand colours, which saves an argument with the
brand guidelines. **Spread** is how many times the
palette is laid along a run.

---

## Tempo and audio

**Tempo** runs free, locks to Resolume's beat or bar, or goes **manual**, which is the mode
to reach for when you want Resolume's own BPM-synced animation, a keyframe or a MIDI fader driving
**Phase**.

Route audio into the **Audio** picker, then:

- **Audio Level** lays the spectrum along the strokes as a brightness gate.
- **Audio Break** lets the bass shove the strokes off the geometry: the breakaway, driven by the
  track.
- The **Waveform** path draws the spectrum itself.

Audio Break is the one worth spending time on: it ties the effect's biggest gesture to the loudest
part of the mix, which is a different feel from a brightness pump.

---

## Presets

Two ways in, with the same looks behind both.

**The Preset control**, at the bottom of the parameter list, has sixteen factory looks. Picking one
sets everything except the edge detector, Phase and Mix, then reads **Custom** again as soon as you
move a slider, so a preset is a starting point rather than a mode.

**Resolume's own preset menu**, the dropdown at the top of the effect's panel, has the same sixteen
plus four that the Preset control doesn't, one for each path no factory look uses. There's nothing
to install: the first time Arena or Avenue loads Outrun, it writes them into
`Documents/Resolume Arena/Presets/Video Effects/SW Outrun/` (or `Resolume Avenue`) before
Resolume reads that folder.

| Preset | Engine | What it is |
| --- | --- | --- |
| **Outrun Grid** | B, Grid | The perspective grid rolling to the beat, in Miami pink. |
| **Neon Sign** | A | The faithful outline, hot-cored, in bar-sign red. |
| **Ghost Echo** | A, Echo | Echoes of the outline drifting outward through teal and pink. |
| **Shattered** | A, Angular | The outline snapped to chrome technical linework. |
| **Scan Damage** | A, Scan | Scanline glitches that kick harder when the bass does. |
| **Laser Tunnel** | B, Rings | Down the tunnel, one ring per bar. |
| **Oscilloscope** | B, Waveform | The routed audio as a holographic trace. Black until audio is routed. |
| **Circuit Pulse** | B, Circuit | Acid-green traces pulsing round a slow board. |
| **Contour Map** | A, Radial trace | Banded rings on the artwork's own shape. |
| **Self Lit** | A, Clip colour | Every outline in the colour of what it outlines, over the footage held back. |
| **Blueprint** | A, Linear trace | A continuous thin line, coloured down one direction. |
| **Alpha Line** | A | A flat white line on a transparent background, for the composition to place. |
| **Smoke Drift** | A, Flow | The outline bent until it's weather coming off the artwork. |
| **Sun Rays** | A, Rays | Every edge thrown as a streak along one heading, in sodium. |
| **Edge Matte** | A | The tuning view: the raw edge mask, for setting the detector. |
| **Tinted Print** | A, Clip x Palette | The palette tinting the clip's own colours, over the footage dimmed. |
| **Hex Floor** | B, Hex | The hex lattice in Vice, on the beat. Menu only. |
| **Lissajous** | B, Lissajous | The Lissajous figure in Laser. Menu only. |
| **Skyline** | B, Skyline | The city skyline over its mountains in Sunset Drive, on the bar. Menu only. |
| **Starburst** | B, Star | The spinning star in Ultraviolet, on the beat. Menu only. |

The menu presets leave the edge detector, Phase, Mix, Opacity and the audio routing alone, because
those belong to your artwork and your rig. Tempo sync and speed are part of each look.

Outrun only replaces a preset it wrote and you haven't changed: edit one and yours stays, delete
one and it stays gone. Delete the whole folder to get them all back, or set
`STOATWORKS_ARENA_PRESETS=off` to stop it writing anything.

---

## If it looks wrong

**Engine B renders nothing.** There's no clip under it. Put a black clip on the layer.

**The trace finds confetti, not an outline.** Raise **Detail** so the detector works at a coarser
scale, then raise **Sensitivity**. Judge both on the **Edges** background.

**A logo with transparency traces badly.** Set **Detect On** to **Alpha**. Its alpha channel is
already a clean outline, and running a brightness detector over it throws that away.

**Everything flickers on video.** Raise **Stability**, then **Detail**. Most edge flicker is the
detector finding texture rather than shape.

**It reads as coloured lines, not neon.** Raise **Core**. The white-hot centre is the effect.

**A thin dark line runs along the middle of a Skyline roof.** A dead-straight horizontal stroke
that lands exactly between two rows of pixels can show one. It's a known fault in how the stroke's
width is measured, not fixed yet.

**Nothing responds to the music.** Nothing is routed on the **Audio** picker, or Audio Level and
Audio Break are both at zero, which is where they start, on purpose.
