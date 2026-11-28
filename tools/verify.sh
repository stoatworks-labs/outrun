#!/usr/bin/env bash
#
# Everything, in the order that fails fastest.
#
# The build is universal on purpose. An arm64-only bundle builds and tests
# perfectly well here and then fails to load in an Intel Resolume, and the
# build log calls it a success either way -- so the architecture is checked
# with lipo, never with the log.
#
#     tools/verify.sh [BUILD_DIR]
#
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD="${1:-$REPO/build-verify}"

cd "$REPO"

step() { printf '\n\033[1m== %s\033[0m\n' "$1"; }
fail() { printf '\033[31mFAIL\033[0m %s\n' "$1"; exit 1; }

#---------------------------------------------------------------------------
# Every shader, through a real GLSL compiler, before a host has to find out.
#
# A shader that will not compile presents to an operator as "the effect does
# nothing", with the real message buried in the diagnostics log -- so without
# this it is caught at run time, in a host, or not at all.
#
# --target-env=opengl4.5 with -fauto-map-locations: glslc targets SPIR-V, which
# demands an explicit layout( location ) on every uniform and varying. Those are
# Vulkan rules and not GLSL ones, and without the flag every shader "fails" for
# reasons that have nothing to do with the code.
#
# glslc is optional -- `brew install shaderc` -- so a machine without it skips
# rather than fails.
#---------------------------------------------------------------------------
shaders_compile() {
	local dir bad=0 n=0 shader

	if ! command -v glslc >/dev/null 2>&1; then
		printf '   skipped: glslc not installed (brew install shaderc)\n'
		return 0
	fi

	dir="$( mktemp -d )"

	python3 - "$dir" <<'SHADERS_PY'
import re, sys, pathlib
out = pathlib.Path( sys.argv[ 1 ] )

# Where this repo keeps its GLSL.
FILES = [
	"source/Shaders.cpp",
]

# Shaders the plugin assembles at run time.
# Mirrors StrokeShaderSource() and PaletteProbeShaderSource() in Shaders.cpp.
ASSEMBLED = {
	"StrokeShader":       [ "#version 410 core\n", "kStrokePreamble", "kStrokeLibrary", "kPaletteGLSL", "kStrokeMain" ],
	"PaletteProbeShader": [ "#version 410 core\n", "probe", "kPaletteGLSL", "probeMain" ],
}

named, unnamed = {}, []
for f in FILES:
	text = pathlib.Path( f ).read_text()
	for m in re.finditer( r'(?:(\w+)\s*(?:\[\s*\])?\s*=\s*)?R"\((.*?)\)"', text, re.S ):
		if m.group( 1 ): named[ m.group( 1 ) ] = m.group( 2 )
		else:            unnamed.append( m.group( 2 ) )
	for m in re.finditer( r'(\w+)\s*=\s*((?:"(?:[^"\\\n]|\\.)*"\s*)+);', text ):
		named.setdefault( m.group( 1 ), "".join(
			s.encode().decode( "unicode_escape" )
			for s in re.findall( r'"((?:[^"\\\n]|\\.)*)"', m.group( 2 ) ) ) )

def emit( name, body ):
	# The vertex shader is the one that writes gl_Position; everything else is a
	# fragment shader. glslc takes the stage from the extension.
	ext = ".vert" if re.search( r"\bgl_Position\s*=", body ) else ".frag"
	( out / ( name + ext ) ).write_text( body )

def piece( p ):
	# An int indexes the raw strings that are not assigned to a name, in source
	# order. A literal starts with #version. Anything else names a constant
	# above -- and a name that has moved is a KeyError here, not a silent skip.
	if isinstance( p, int ):       return unnamed[ p ]
	if p.startswith( "#version" ): return p
	return named[ p ]

for name, body in named.items():
	if body.lstrip().startswith( "#version" ) and "void main" in body:
		emit( name, body )

for name, parts in ASSEMBLED.items():
	emit( name, "".join( piece( p ) for p in parts ) )
SHADERS_PY

	for shader in "$dir"/*.vert "$dir"/*.frag; do
		[ -e "$shader" ] || continue
		n=$(( n + 1 ))
		if ! glslc --target-env=opengl4.5 -fauto-map-locations \
			   "$shader" -o /dev/null 2>"$dir/err"; then
			printf '   %s does not compile\n' "$( basename "$shader" )"
			sed "s|$dir/||; s|^|      |" "$dir/err"
			bad=$(( bad + 1 ))
		fi
	done

	if [ "$n" -eq 0 ]; then
		# No shaders at all is a FAILURE, not a pass. It means the extraction
		# above has lost track of where this repo keeps its GLSL, and a check
		# that silently looks at nothing is worse than no check.
		printf '   no shaders were extracted -- the extraction has gone stale\n'
		rm -rf "$dir"
		return 1
	fi

	if [ "$bad" -eq 0 ]; then
		printf '   %d shaders, all compile\n' "$n"
	fi
	rm -rf "$dir"
	return "$bad"
}

#---------------------------------------------------------------------------
step "Shaders"
#---------------------------------------------------------------------------
shaders_compile || fail "a shader does not compile"

#---------------------------------------------------------------------------
step "Submodule"
#---------------------------------------------------------------------------
if [[ ! -f external/ffgl/CMakeLists.txt ]]; then
	fail "FFGL SDK missing -- run: git submodule update --init --recursive"
fi
echo "ok   FFGL SDK present at $(git -C external/ffgl rev-parse --short HEAD)"

#---------------------------------------------------------------------------
step "Build (universal)"
#---------------------------------------------------------------------------
cmake -B "$BUILD" -DCMAKE_BUILD_TYPE=Release >/dev/null
cmake --build "$BUILD" -j"$(sysctl -n hw.ncpu)" >/dev/null
echo "ok   built"

#---------------------------------------------------------------------------
step "Bundles"
#---------------------------------------------------------------------------
for name in "Outrun"; do
	binary="$BUILD/$name.bundle/Contents/MacOS/$name"

	[[ -f "$binary" ]] || fail "$name: no binary at $binary"

	# Universal. The failure this catches ships a plugin that simply does not
	# appear in half the Resolume installs it is given to.
	arches="$(lipo -archs "$binary")"
	[[ "$arches" == *arm64* ]]  || fail "$name: no arm64 slice (got: $arches)"
	[[ "$arches" == *x86_64* ]] || fail "$name: no x86_64 slice (got: $arches)"

	# The entry point. A bundle whose registration got dropped by the linker
	# still loads and still exports this -- the OBJECT-library note in
	# CMakeLists.txt is what actually guards the registration; this catches a
	# build that produced no module at all.
	# Captured, then matched from a herestring -- never `nm ... | grep -q`.
	# Under `set -o pipefail` a `grep -q` that finds its match exits
	# immediately, the writer upstream takes SIGPIPE, and the PIPELINE
	# reports failure even though the symbol is there. It is output-size
	# dependent, so it fires on the bigger binary first and looks
	# intermittent. A herestring is not a pipeline, so nothing can SIGPIPE.
	symbols=$( nm -gU "$binary" 2>/dev/null || true )
	grep -q '_plugMain' <<<"$symbols" || fail "$name: plugMain not exported"

	echo "ok   $name: $arches, plugMain exported"
done

#---------------------------------------------------------------------------
step "Checks"
#---------------------------------------------------------------------------
# The palette lookup is the one piece of GLSL with a CPU mirror; the contact
# sheets prove every path and break mode is alive and distinct -- which
# exercises the field producers, the warps, the width normalisation and the
# glow, all at once, in both variants.
"$BUILD/outruntest" --palettes
"$BUILD/outruntest" --paths "$BUILD/paths-sheet.png"
"$BUILD/outruntest" --breaks "$BUILD/breaks-sheet.png"
# The factory presets get the same treatment, and need it more: a preset is a
# table of numbers with nothing to stop two entries drifting onto the same
# picture, and this is also the only check that drives applyPreset at all.
"$BUILD/outruntest" --presets "$BUILD/presets-sheet.png"
# And that a preset SURVIVES being chosen. The sheet above renders, and a
# render drives no parameter echo -- so it cannot see the host restating the
# values it held before the preset, which is what used to drop every preset
# straight back to Custom in real Resolume. See hostIsRestatingItself.
"$BUILD/outruntest" --preset-echo
# The host clock: whichever unit the host counts in, and then the phase on
# Resolume's own clock -- Arena 7.29 sends about 88,000 seconds, where a
# float phase steps in 1/64 of a cycle. --late checks the phase the shaders
# get at 1 s, at Arena's clock and at ten days; --late-raw hands them the
# unwrapped phase, as 1.0.7 did, and must fail, or the check is blind.
"$BUILD/outruntest" --clock
"$BUILD/outruntest" --late
if "$BUILD/outruntest" --late-raw >/dev/null 2>&1; then
	fail "--late-raw passed: the late-clock check can no longer see an unwrapped phase"
fi
echo "ok   --late-raw fails, as it must"
# The Lissajous chords: within 2.5 px of the curve at 1080p up to the default
# Path Detail, and the circles that let the shader skip them hold them.
# --curve-even measures 1.0.7's 48 even chords and must fail.
"$BUILD/outruntest" --curve | tail -1
if "$BUILD/outruntest" --curve-even >/dev/null 2>&1; then
	fail "--curve-even passed: the chord check can no longer see a polygon"
fi
echo "ok   --curve-even fails, as it must"

#---------------------------------------------------------------------------
step "Arena presets"
#---------------------------------------------------------------------------
# presets/arena.json is generated from source/Presets.h, and the XML CMake
# compiles in is built from it by stoatworks-backend/resolume-presets. Both
# must be current. The kit lives outside this repo, so a machine without the
# backend checkout skips that half.
python3 tools/arena_presets_table.py --check || fail "presets/arena.json is stale"
KIT="${ARENA_PRESETS_KIT:-$HOME/Projects/infrastructure/stoatworks-backend/resolume-presets/arena_presets.py}"
if [[ -f "$KIT" ]]; then
	python3 "$KIT" build . --check | tail -1 || fail "the preset XML is stale"
else
	echo "   skipped the XML: no preset kit at $KIT (set ARENA_PRESETS_KIT)"
fi

#---------------------------------------------------------------------------
step "Dead controls"
#---------------------------------------------------------------------------
# The only thing that catches a uniform whose name does not match the C++.
python3 tools/sweep.py --build "$(basename "$BUILD")"

printf '\n\033[32mall green\033[0m\n'
