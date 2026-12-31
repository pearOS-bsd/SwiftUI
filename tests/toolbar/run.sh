#!/bin/sh
# tests/toolbar: `.toolbar` items in the window's toolbar.  Built against Apple's SwiftUI and run twice, on Apple's and
# unchanged on ours.  macOS with a window session.
# usage (from the repository root): sh tests/toolbar/run.sh DIR-WITH-OUR-SwiftUI.framework
set -e
out=$(cd "$1" && pwd)
swiftc -swift-version 5 -target x86_64-apple-macos15.0 -parse-as-library -o "$out/toolbar" tests/toolbar/main.swift
"$out/toolbar" -ApplePersistenceIgnoreState YES > "$out/toolbar.apple" 2> "$out/toolbar.apple.err" ||
    { cat "$out/toolbar.apple"; tail -20 "$out/toolbar.apple.err"; echo "FAIL apple"; exit 1; }
DYLD_FRAMEWORK_PATH="$out" "$out/toolbar" -ApplePersistenceIgnoreState YES > "$out/toolbar.ours" 2> "$out/toolbar.ours.err" ||
    { cat "$out/toolbar.ours"; grep -v '^objc' "$out/toolbar.ours.err" | head -20; echo "FAIL ours"; exit 1; }
grep '^row' "$out/toolbar.apple.err" "$out/toolbar.ours.err" || true
if diff "$out/toolbar.apple" "$out/toolbar.ours"; then
    cat "$out/toolbar.apple"
    echo "toolbar: same as Apple's"
else
    echo "FAIL: not the same as Apple's (< Apple's, > ours)"
    exit 1
fi
