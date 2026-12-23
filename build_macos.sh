#!/bin/bash
# Build OpenClaw as a native macOS binary (arm64 on Apple Silicon).
# Usage: ./build_macos.sh [--run]
set -euo pipefail
cd "$(dirname "$0")"

command -v brew >/dev/null || { echo "Homebrew is required: https://brew.sh" >&2; exit 1; }
missing=()
for pkg in cmake sdl2 sdl2_mixer sdl2_ttf sdl2_image sdl2_gfx; do
    [ -e "$(brew --prefix)/opt/$pkg" ] || missing+=("$pkg")
done
[ ${#missing[@]} -eq 0 ] || brew install "${missing[@]}"

mkdir -p build
log=build/build.log
{ cmake -S . -B build && cmake --build build -j "${JOBS:-4}"; } > "$log" 2>&1 ||
    { grep -E 'error|Error' "$log" | head -20 >&2; echo "Build failed, see $log" >&2; exit 1; }

arch=$(lipo -archs Build_Release/openclaw)
if [ "$(sysctl -n hw.optional.arm64 2>/dev/null)" = 1 ] && [ "$arch" != arm64 ]; then
    echo "Expected an arm64 binary, got: $arch" >&2; exit 1
fi
echo "Built Build_Release/openclaw ($arch)"

if [ ! -f Build_Release/CLAW.REZ ]; then
    echo "To play, copy CLAW.REZ from the original game into Build_Release/"
    if [ "${1:-}" = --run ]; then exit 1; fi
elif [ "${1:-}" = --run ]; then
    cd Build_Release && exec ./openclaw
fi
