#pragma once

/**
    The source variant's generator paths.

    C++ carries the enum, the names and the one path solved on the CPU (the
    Lissajous chords, SolveLissajous); the distance functions live in the
    stroke shader (Shaders.cpp) and nowhere else. That follows the fleet's
    split (orrery's Shapes.h): the harness proves each path is *alive and
    distinct* -- by contact sheet and by sweep -- rather than mirroring per-pixel
    distance maths a second time to restate the shader.

    Every path is a pure function of (uv, phase, scale, detail, horizon, and
    for Waveform the smoothed spectrum). No state, so nothing drifts with the
    frame rate, beat sync is free, and any frame renders on its own.
*/
namespace outrun
{

enum class Path
{
	Grid = 0,   ///< The perspective ground grid with the striped sun. The flagship.
	Lissajous,  ///< A marched harmonic curve; non-integer ratios precess.
	Hex,        ///< A scrolling hexagonal lattice.
	Circuit,    ///< PCB traces: per-cell hashed motifs that stay connected.
	Skyline,    ///< A hashed roofline over folded-noise mountains, on parallax.
	Rings,      ///< Log-spaced tunnel rings with spokes.
	Star,       ///< A five-pointed star outline, spinning.
	Waveform,   ///< The smoothed spectrum as a mirrored oscilloscope trace.

	Count
};

const char* PathName( Path path );

/// The Lissajous path's chords, the one path solved on the CPU: segments + 1
/// points (segments at most kSolveLissajousMax), x, y and the curve parameter
/// (0..1) interleaved, in uv:
///
///     P(tau) = 0.5 + 0.5 scale ( cos( a tau + turn ) / aspect, sin( b tau ) )
///
/// over tau 0..2pi. Placed where they are needed, not evenly in tau: starting
/// from 16 even chords, the one whose curve strays furthest from it is split
/// at that worst point, again and again until the budget is spent. The curve
/// parameter rides along so the palette still runs evenly along the curve.
///
/// `groups` gets a bounding circle (x, y, radius, 0, in uv) for each run of
/// `groupSize` chords, which the shader uses to skip the runs nowhere near a
/// pixel: ceil( segments / groupSize ) of them.
constexpr int kSolveLissajousMax = 128;
void SolveLissajous( float a, float b, float turn, float scale, float aspect,
                     int segments, float* xyt, int groupSize, float* groups );

} // namespace outrun
