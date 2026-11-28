# outrun

> **AI-assisted project.** This codebase was created with [Claude](https://claude.com/claude-code)
> (Anthropic), directed and reviewed by a human author. The palette lookup is
> mirrored in C++ and checked against the GLSL that ships. The path and
> breakaway maths only exists on the GPU, with no mirror, so it's proven another
> way: contact sheets render every path and every break mode and assert that each
> one is live and different from its neighbours, and a control sweep fails if any
> parameter turns out to do nothing (see
> [Building and testing](#building-and-testing)).

Neon synthwave strokes for Resolume Arena and Avenue, for whenever the brief
says "more eighties". It's **one** FFGL effect plugin (`OU01`) with an
**Engine** dropdown that picks between two engines:

- **Engine A — Trace** finds the outlines in whatever is on the layer and
  draws them as continuous glowing neon tubes, then lets them **break
  away** from the actual geometry: echoes drifting outward, outlines snapped to
  45° technical linework, scanline glitches, a flow field, comet rays. Break
  Amount morphs from the faithful outline to the synthetic pattern.
- **Engine B — Paths** generates neon paths from nothing: the perspective grid
  with the striped sun, tunnel rings, hex lattices, circuit traces, a city
  skyline over folded mountains, a spinning star, a Lissajous figure, or the
  routed audio as a mirrored oscilloscope trace. It's an effect either way, so
  Engine B needs a clip under it; the Background modes decide whether that clip
  shows.

Strokes are coloured from sixteen authored synthwave palettes, from two
swatches, or from the clip's own colours along its own outline. Everything can
run free, locked to Resolume's beat or bar, or driven manually, and the
spectrum of any routed audio can gate the strokes, drive the breakaway, or be
the picture itself.

**Video:** [What it does, in 49 seconds](https://www.youtube.com/watch?v=x1Qe6OMdTlQ)
**Try it live:** [outrun.stoatworks-labs.com](https://outrun.stoatworks-labs.com), the same GLSL in your browser

The [project page](https://stoatworks-labs.com/software/outrun/) has the downloads, the [user guide](https://stoatworks-labs.com/software/outrun/guide/) and the video.

![The perspective grid](docs/grid.png)

## Install

Drop the bundle (macOS) or the DLL (Windows) into Resolume's plugin folder,
then restart Resolume:

    ~/Documents/Resolume Arena/Extra Effects      (or "Resolume Avenue")

The released macOS builds are Developer ID-signed and notarised, so they load
without a Gatekeeper step; the Windows builds are unsigned and SmartScreen warns
once (`docs/UNSIGNED.md` covers that, and a bundle you build yourself). Or build
from source:

    git clone --recursive https://github.com/stoatworks-labs/outrun
    cd outrun
    cmake -B build -DCMAKE_BUILD_TYPE=Release
    cmake --build build
    cmake --install build

"Outrun" appears under Effects. Engine B needs a clip under it, any clip: a solid
black one works, and the Background modes decide whether the clip shows.

## The controls, briefly

- **Engine**: A traces the clip, B generates paths.
- **Engine A — Trace**: what counts as an outline. `Detect On` picks the
  channel (Luma or Alpha is right for artwork either way), `Sensitivity` and
  `Softness` set the threshold, `Detail` the scale, `Stability` how long an
  edge survives a flickery frame. Set them against the `Edges` background,
  which shows the raw mask. `Trace` decides how colour runs along the
  outline.
- **Engine B — Paths**: which generator, its size, its density, and where
  the horizon sits.
- **Stroke**: tube `Width` in pixels, and `Core`, how much of the tube
  saturates to white.
- **Breakaway**: the mode, the amount (0 is the faithful geometry), a
  per-mode spread, and a per-copy palette shift.
- **Colour**: palette or clip colours, palette cycles per run (`Spread`),
  saturation, brightness.
- **Tempo**: free-running, beat- or bar-locked, or manual (drive `Phase` from
  Resolume's own animation).
- **Audio**: route audio into the `Audio` picker; `Audio Level` lays the
  spectrum along the strokes as a brightness gate, `Audio Break` lets the
  bass shove the strokes off the geometry. The `Waveform` path draws the
  spectrum itself.
- **Preset**: sixteen factory looks, below.

## Presets

The **Preset** control at the bottom has sixteen looks. Eight are built round
Engine B and the neon sign: Outrun Grid, Neon Sign, Ghost Echo, Shattered, Scan
Damage, Laser Tunnel, Oscilloscope and Circuit Pulse. Eight are Engine A looks
that reach the traces, break modes, colour modes and backgrounds those eight
don't: Contour Map, Self Lit, Blueprint, Alpha Line, Smoke Drift, Sun Rays, Edge
Matte and Tinted Print. Picking one sets everything except the edge detector,
Phase and Mix.

From v1.0.8 they're also in **Resolume's own preset menu**, the dropdown at the
top of the effect's panel, with four more the Preset control doesn't have, one
for each path no factory look uses:

- **Hex Floor**: the hex lattice in Vice, on the beat.
- **Lissajous**: the Lissajous figure in Laser.
- **Skyline**: the city skyline over its mountains in Sunset Drive, on the bar.
- **Starburst**: the spinning star in Ultraviolet, on the beat.

There's nothing to install. The first time Arena or Avenue loads Outrun, it
writes them into `Documents/Resolume Arena/Presets/Video Effects/SW Outrun/`
before Resolume reads that folder, so they're there on the first launch.
They're ordinary Resolume presets. They leave the edge detector, Phase, Mix,
Opacity and the audio routing alone, because those belong to your artwork and
your rig; tempo sync and speed are part of each look, as they are on the Preset
control. Outrun only replaces a preset it wrote and you haven't changed: edit
one and yours stays, and delete one and it stays gone. Delete the whole folder
to get them all back. Set `STOATWORKS_ARENA_PRESETS=off` to stop it writing
anything.

## Smooth on Resolume's clock

Resolume's clock isn't small. Arena 7.29 on macOS sends about 88,000 seconds a
minute after it starts, because it counts from long before Arena did, and in
**Beat** sync at 120 BPM that's 176,000 beats. Up to v1.0.7 Outrun handed that
to the GPU as a single float, which at that size moves in steps of 1/64 of a
cycle, so the grid lurched and the skyline's buildings snapped instead of
sliding.

From v1.0.8 the phase stays in double precision on the CPU and is wrapped at
10,000 cycles before the GPU sees it. Every periodic part of the paths and
break modes fits a whole number of times into 100, so those can't see a wrap.
The hashed layouts (the Hex, Circuit and Skyline paths, and Scan's glitch
slots) cut to a new arrangement once per wrap: every 22 hours at the default
Speed in Beat sync at 128 BPM, every 39 minutes at full Speed.
`outruntest --late` drives the plugin's own clock at 1 second, at Arena's
measured time and at ten days, and checks the picture against one drawn with
the phase pinned. The same check on v1.0.7's clock fails.

## Smoother paths

From v1.0.8:

- **Lissajous** was drawn as 48 straight chords spaced evenly along the curve,
  so the figure was a polygon: at the default Path Detail a chord sagged up to
  11 pixels inside the curve at 1080p. It's 120 chords now, placed where the
  curve needs them, and the worst sag at the default is 1.4 pixels.
  `outruntest --curve` measures it across the whole Path Detail range. It
  costs a little more: 0.77 ms a frame at 1080p on an Apple M4 Max,
  where 1.0.7 took 0.62, and 2.8 ms with the Echo break mode, where it took
  2.0. At the highest Path Detail settings, where the figure winds up to nine
  times round, 120 chords still show corners.
- **Skyline** drew its buildings' walls as a faint line one or two pixels wide,
  a side effect of how the stroke width is measured. The walls are strokes
  now, the same weight as the roofs, and the mountains sit behind the
  buildings, tall enough to show above them.
- **Chroma** edge detection now reads straight colour, like Luma. Resolume
  hands an effect premultiplied pixels, so a soft alpha edge read as a
  saturation ramp.

<!-- downloads:start -->

## Download

**[v1.0.7](https://github.com/stoatworks-labs/outrun/releases/tag/v1.0.7)** — prebuilt for macOS and Windows. Pick your platform:

<details>
<summary><b>macOS</b> — Universal (Apple Silicon + Intel)</summary>

| Build | Download | Size |
| --- | --- | --- |
| Universal (Apple Silicon + Intel) · .dmg disk image | [`outrun-1.0.7-macos-universal.dmg`](https://github.com/stoatworks-labs/outrun/releases/download/v1.0.7/outrun-1.0.7-macos-universal.dmg) | 240 KB |
| Universal (Apple Silicon + Intel) · .zip archive | [`outrun-macos-universal.zip`](https://github.com/stoatworks-labs/outrun/releases/latest/download/outrun-macos-universal.zip) | 203 KB |

</details>

<details>
<summary><b>Windows</b> — x64</summary>

| Build | Download | Size |
| --- | --- | --- |
| x64 · .exe installer | [`outrun-1.0.7-windows-x86_64-setup.exe`](https://github.com/stoatworks-labs/outrun/releases/download/v1.0.7/outrun-1.0.7-windows-x86_64-setup.exe) | 228 KB |
| x64 · .zip archive | [`outrun-windows-x86_64.zip`](https://github.com/stoatworks-labs/outrun/releases/latest/download/outrun-windows-x86_64.zip) | 124 KB |

</details>

All builds, checksums and release notes: [github.com/stoatworks-labs/outrun/releases](https://github.com/stoatworks-labs/outrun/releases).

macOS builds are signed and notarised and open normally. The Windows builds are unsigned, so SmartScreen warns once.

<!-- downloads:end -->

## Building and testing

C++17 + GLSL 4.10, CMake, FFGL 2.1 (SDK vendored as a submodule). macOS
builds are universal (arm64 + x86_64); Windows needs GLEW via vcpkg.

The offline harness renders the plugin's own classes, headless:

    ./build/outruntest --out /tmp/frame.png            # Engine A over a test card
    ./build/outruntest --set "Engine=1" --out ...      # Engine B, the grid
    ./build/outruntest --paths /tmp/paths.png          # every path, checked distinct
    ./build/outruntest --breaks /tmp/breaks.png        # every break mode, likewise
    ./build/outruntest --palettes                      # GLSL palettes vs the C++ bake
    ./build/outruntest --late                          # smooth on Resolume's big clock
    ./build/outruntest --curve                         # the Lissajous chords stay on the curve
    ./build/outruntest --bench                         # a frame's cost, 720p to 4K
    python3 tools/sweep.py                             # no control is silently dead
    tools/verify.sh                                    # all of it

<!-- attributions:start -->
This project is built on other people's work — see [ATTRIBUTIONS.md](ATTRIBUTIONS.md).
<!-- attributions:end -->

## Licence

MIT. The palettes are authored for this repo; nothing is imported from
non-MIT palette collections.
