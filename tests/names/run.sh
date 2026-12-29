#!/bin/sh
# tests/names against Apple's SwiftUI.  macOS with a window session.
# usage (from the repository root, after tests/window/run-unmodified.sh OUT): sh tests/names/run.sh OUT
# The program compiled against Apple's SwiftUI is run unchanged on ours; the two outputs must be equal.
set -e
out=$(cd "$1" && pwd)
swiftc -O tests/names/main.swift -o "$out/names"
nm -um "$out/names" | sed -n 's/.* external \([^ ]*\) (from SwiftUI)$/\1/p' | sort -u > "$out/names.want"
nm -gUj "$out/SwiftUI.framework/Versions/A/SwiftUI" | sort -u > "$out/have"
comm -23 "$out/names.want" "$out/have" > "$out/names.missing"
echo "imports $(wc -l < "$out/names.want"), missing $(wc -l < "$out/names.missing")"
"$out/names" > "$out/names.apple" 2> "$out/names.apple.err"
cat "$out/names.apple"
test ! -s "$out/names.missing" || { cat "$out/names.missing"; exit 1; }
DYLD_FRAMEWORK_PATH="$out" "$out/names" > "$out/names.ours" 2> "$out/names.ours.err" ||
    { grep -v '^objc' "$out/names.ours.err" | head -20; exit 1; }
grep -v ViewRendererVendor "$out/names.ours" | diff "$out/names.apple" -
echo "names, unchanged program: same as Apple's"
