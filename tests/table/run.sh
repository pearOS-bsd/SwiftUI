#!/bin/sh
# tests/table: a sortable, customizable Table.  Built against Apple's SwiftUI and run twice, on Apple's and unchanged on
# ours.  macOS with a window session.  usage (from the repository root): sh tests/table/run.sh DIR-WITH-OUR-SwiftUI.framework
set -e
out=$(cd "$1" && pwd)
swiftc -swift-version 5 -target x86_64-apple-macos15.0 -parse-as-library -o "$out/table" tests/table/main.swift
"$out/table" -ApplePersistenceIgnoreState YES > "$out/table.apple" 2> "$out/table.apple.err" ||
    { cat "$out/table.apple"; tail -20 "$out/table.apple.err"; echo "FAIL apple"; exit 1; }
DYLD_FRAMEWORK_PATH="$out" "$out/table" -ApplePersistenceIgnoreState YES > "$out/table.ours" 2> "$out/table.ours.err" ||
    { cat "$out/table.ours"; grep -v '^objc' "$out/table.ours.err" | head -20; echo "FAIL ours"; exit 1; }
if diff "$out/table.apple" "$out/table.ours"; then
    cat "$out/table.apple"
    echo "table: same as Apple's"
else
    echo "FAIL: not the same as Apple's (< Apple's, > ours)"
    exit 1
fi
