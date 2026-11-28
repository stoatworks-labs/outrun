#include "Paths.h"

#include <algorithm>
#include <array>
#include <cmath>

namespace outrun
{

const char* PathName( Path path )
{
	switch( path )
	{
	case Path::Grid:      return "Grid";
	case Path::Lissajous: return "Lissajous";
	case Path::Hex:       return "Hex";
	case Path::Circuit:   return "Circuit";
	case Path::Skyline:   return "Skyline";
	case Path::Rings:     return "Rings";
	case Path::Star:      return "Star";
	case Path::Waveform:  return "Waveform";
	default:              return "?";
	}
}

namespace
{
struct Chord
{
	double t0, t1;//curve parameter at the ends
	double sag;   //worst distance of the curve inside it from the chord
	double split; //the parameter where that worst point is
};
} // namespace

void SolveLissajous( float a, float b, float turn, float scale, float aspect,
                     int segments, float* xyt, int groupSize, float* groups )
{
	constexpr double kTwoPi = 6.283185307179586;
	constexpr int kProbes = 16;//curve samples measured inside each chord
	const double r = 0.5 * static_cast< double >( scale );

	//Measured in screen heights (x not yet divided by the aspect), so a sag is
	//judged as it looks, not as it is stored.
	const auto point = [&]( double tau, double& x, double& y )
	{
		x = r * std::cos( a * tau + turn );
		y = r * std::sin( b * tau );
	};
	const auto measure = [&]( double t0, double t1 )
	{
		Chord c{ t0, t1, 0.0, 0.5 * ( t0 + t1 ) };
		double ax, ay, bx, by;
		point( t0, ax, ay );
		point( t1, bx, by );
		const double vx = bx - ax, vy = by - ay, vv = std::max( vx * vx + vy * vy, 1e-18 );
		for( int k = 1; k <= kProbes; ++k )
		{
			const double tau = t0 + ( t1 - t0 ) * k / ( kProbes + 1.0 );
			double px, py;
			point( tau, px, py );
			const double h = std::clamp( ( ( px - ax ) * vx + ( py - ay ) * vy ) / vv, 0.0, 1.0 );
			const double dx = px - ax - vx * h, dy = py - ay - vy * h;
			const double d = dx * dx + dy * dy;
			if( d > c.sag )
			{
				c.sag = d;
				c.split = tau;
			}
		}
		return c;
	};

	//Start even, then keep splitting whichever chord sags furthest, at its
	//worst point, until the budget is spent. Even spacing in the parameter
	//alone left hairpins -- the tight reversals at the figure's edges -- to one
	//chord across both legs; spacing by curvature did no better, because a
	//hairpin's curvature is high only over a stretch too short to earn points.
	std::array< Chord, kSolveLissajousMax > chords{};
	int count = std::min( 16, segments );
	for( int i = 0; i < count; ++i )
		chords[ static_cast< size_t >( i ) ] = measure( kTwoPi * i / count, kTwoPi * ( i + 1 ) / count );
	while( count < segments )
	{
		int worst = 0;
		for( int i = 1; i < count; ++i )
			if( chords[ static_cast< size_t >( i ) ].sag > chords[ static_cast< size_t >( worst ) ].sag )
				worst = i;
		const Chord c = chords[ static_cast< size_t >( worst ) ];
		for( int i = count; i > worst + 1; --i )
			chords[ static_cast< size_t >( i ) ] = chords[ static_cast< size_t >( i - 1 ) ];
		chords[ static_cast< size_t >( worst ) ]     = measure( c.t0, c.split );
		chords[ static_cast< size_t >( worst + 1 ) ] = measure( c.split, c.t1 );
		++count;
	}

	for( int j = 0; j <= count; ++j )
	{
		const double tau = j == count ? kTwoPi : chords[ static_cast< size_t >( j ) ].t0;
		double x, y;
		point( tau, x, y );
		xyt[ j * 3 + 0 ] = static_cast< float >( 0.5 + x / aspect );
		xyt[ j * 3 + 1 ] = static_cast< float >( 0.5 + y );
		xyt[ j * 3 + 2 ] = static_cast< float >( tau / kTwoPi );
	}

	//A circle round a run's points holds its chords too: a chord is made of
	//points between two of them.
	for( int g = 0; g * groupSize < count; ++g )
	{
		const int j0 = g * groupSize, j1 = std::min( j0 + groupSize, count );
		double cx = 0.0, cy = 0.0;
		for( int j = j0; j <= j1; ++j )
		{
			cx += xyt[ j * 3 ];
			cy += xyt[ j * 3 + 1 ];
		}
		cx /= ( j1 - j0 + 1 );
		cy /= ( j1 - j0 + 1 );
		double rr = 0.0;
		for( int j = j0; j <= j1; ++j )
			rr = std::max( rr, std::hypot( xyt[ j * 3 ] - cx, xyt[ j * 3 + 1 ] - cy ) );
		groups[ g * 4 + 0 ] = static_cast< float >( cx );
		groups[ g * 4 + 1 ] = static_cast< float >( cy );
		groups[ g * 4 + 2 ] = static_cast< float >( rr * 1.0001 + 1e-6 );//never a hair short
		groups[ g * 4 + 3 ] = 0.0f;
	}
}

} // namespace outrun
