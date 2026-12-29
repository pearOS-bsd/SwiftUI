#!/bin/sh
# Programs built against Apple's frameworks that use parts of the system around SwiftUI, run unchanged on ours.
# usage (from the repository root): sh tests/system/run.sh DIR-WITH-OUR-SwiftUI.framework      (window session)
set -e
out=$(cd "$1" && pwd)
swiftc -o "$out/observation" tests/system/observation.swift
swiftc -o "$out/alert" tests/system/alert.swift
for p in observation alert; do
    DYLD_FRAMEWORK_PATH="$out" "$out/$p" > "$out/$p.out" 2> "$out/$p.err" || { grep -v '^objc' "$out/$p.err" | head; echo "FAIL $p"; exit 1; }
    cat "$out/$p.out"
done
grep -q '^body n=3' "$out/observation.out"
grep -q '^still up, ok' "$out/alert.out"
echo "ok observation alert"
