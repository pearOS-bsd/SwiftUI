#!/bin/sh
# tests/imagerenderer against Apple's SwiftUI.  macOS.
# usage (from the repository root, after tests/window/run-unmodified.sh OUT): sh tests/imagerenderer/run.sh OUT
# The program compiled against Apple's SwiftUI is run unchanged on ours; the two outputs are compared.
set -e
out=$(cd "$1" && pwd)
swiftc -swift-version 5 -O tests/imagerenderer/main.swift -o "$out/imagerenderer"
"$out/imagerenderer" > "$out/imagerenderer.apple"
cat "$out/imagerenderer.apple"
DYLD_FRAMEWORK_PATH="$out" "$out/imagerenderer" > "$out/imagerenderer.ours" 2> "$out/imagerenderer.err" ||
    { grep -v '^objc' "$out/imagerenderer.err" | head -20; exit 1; }
diff "$out/imagerenderer.apple" "$out/imagerenderer.ours" || true
python3 tests/imagerenderer/compare.py "$out/imagerenderer.apple" "$out/imagerenderer.ours"
