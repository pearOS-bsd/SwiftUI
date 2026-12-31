#!/bin/sh
# tests/keyframes: the values of KeyframeTimeline.  Built against Apple's SwiftUI and run twice, on Apple's and
# unchanged on ours.  macOS.
# usage (from the repository root): sh tests/keyframes/run.sh DIR-WITH-OUR-SwiftUI.framework
set -e
out=$(cd "$1" && pwd)
swiftc -swift-version 5 -target x86_64-apple-macos15.0 -o "$out/keyframes" tests/keyframes/main.swift
"$out/keyframes" > "$out/keyframes.apple" 2> "$out/keyframes.apple.err" ||
    { cat "$out/keyframes.apple"; tail -20 "$out/keyframes.apple.err"; echo "FAIL apple"; exit 1; }
DYLD_FRAMEWORK_PATH="$out" "$out/keyframes" > "$out/keyframes.ours" 2> "$out/keyframes.ours.err" ||
    { cat "$out/keyframes.ours"; grep -v '^objc' "$out/keyframes.ours.err" | head -20; echo "FAIL ours"; exit 1; }
if diff "$out/keyframes.apple" "$out/keyframes.ours"; then
    cat "$out/keyframes.apple"
    echo "keyframes: same as Apple's"
else
    echo "FAIL: not the same as Apple's (< Apple's, > ours)"
    exit 1
fi
