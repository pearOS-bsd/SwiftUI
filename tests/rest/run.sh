#!/bin/sh
# tests/rest against Apple's SwiftUI.  macOS 26 with a window session.
# usage (from the repository root, after tests/window/run-unmodified.sh OUT): sh tests/rest/run.sh OUT
# The program compiled against Apple's SwiftUI is run unchanged on ours; the two outputs must be equal.
set -e
out=$(cd "$1" && pwd)
swiftc -swift-version 5 -O tests/rest/main.swift -o "$out/rest"
nm -um "$out/rest" | sed -n 's/.* external \([^ ]*\) (from SwiftUI)$/\1/p' | sort -u > "$out/rest.want"
nm -gUj "$out/SwiftUI.framework/Versions/A/SwiftUI" | sort -u > "$out/have"
comm -23 "$out/rest.want" "$out/have" > "$out/rest.missing"
echo "imports $(wc -l < "$out/rest.want"), missing $(wc -l < "$out/rest.missing")"
"$out/rest" > "$out/rest.apple" 2> "$out/rest.apple.err"
cat "$out/rest.apple"
test ! -s "$out/rest.missing" || { cat "$out/rest.missing"; exit 1; }
DYLD_FRAMEWORK_PATH="$out" "$out/rest" > "$out/rest.ours" 2> "$out/rest.ours.err" ||
    { cat "$out/rest.ours"; grep -v '^objc' "$out/rest.ours.err" | head -20; exit 1; }
# the vendor line is printed by our test support only
grep -v '^SwiftUI ViewRendererVendor' "$out/rest.ours" | diff "$out/rest.apple" -
echo "rest, unchanged program: same as Apple's"
