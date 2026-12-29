#!/bin/sh
# tests/symbols against Apple's SwiftUI.  macOS.
# usage (from the repository root, after tests/window/run-unmodified.sh OUT): sh tests/symbols/run.sh OUT
# The sizes and baselines of the symbols and the system colours must be equal.  The pixels are written to OUT and only
# printed: ours draws the glyph's bitmap where Apple draws its paths.  ImageRenderer of ours draws no text ("label"), and
# the bordered button style differs ("button"); both are left out of the comparison.
set -e
out=$(cd "$1" && pwd)
swiftc -O tests/symbols/main.swift -o "$out/symbols"
swiftc -O tests/symbols/colors.swift -o "$out/colors"
mkdir -p "$out/symbols-apple" "$out/symbols-ours"
"$out/symbols" "$out/symbols-apple" > "$out/symbols.apple" 2>/dev/null
"$out/colors" > "$out/colors.apple" 2>/dev/null
DYLD_FRAMEWORK_PATH="$out" "$out/symbols" "$out/symbols-ours" > "$out/symbols.ours" 2> "$out/symbols.ours.err"
DYLD_FRAMEWORK_PATH="$out" "$out/colors" > "$out/colors.ours" 2> "$out/colors.ours.err"
diff "$out/colors.apple" "$out/colors.ours"
paste -d'|' "$out/symbols.apple" "$out/symbols.ours" | tr '|' '\n'
grep -Ev '^button ' "$out/symbols.apple" | sed 's/ image .*//; s/ no image//' > "$out/symbols.apple.cmp"
grep -Ev '^button ' "$out/symbols.ours" | sed 's/ image .*//; s/ no image//' | diff "$out/symbols.apple.cmp" -
# every symbol that Apple draws, ours draws
if grep -v '^unknown ' "$out/symbols.ours" | grep -E 'no image|sum \[0, 0, 0, 0\]'; then exit 1; fi
echo "symbols and system colours: as Apple's"
