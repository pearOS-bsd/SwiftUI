#!/bin/sh
# tests/window built against Apple's SwiftUI (swiftc), run unchanged on ours.  macOS with a window session.
# usage (from the repository root): sh tests/window/run-unmodified.sh OUT-DIR
# Fails if ours lacks an imported symbol, or the program does not reach "window up" on our SwiftUI.
set -e
mkdir -p "$1"
out=$(cd "$1" && pwd)
swiftc -O tests/window/ours/Sources/*.swift -o "$out/window-apple"
# SCRATCH: build folder of another of our test packages, to reuse its SwiftUI (absolute path)
scratch=${SCRATCH:-$PWD/tests/window/ours/.build}
swift build --package-path tests/window/ours --scratch-path "$scratch"
build=$(swift build --package-path tests/window/ours --scratch-path "$scratch" --show-bin-path)
sh tools/pack-framework.sh "$build" Window "$out"
# the program's imports from "SwiftUI" (all of them: also names that do not start with $s7SwiftUI)
nm -um "$out/window-apple" | sed -n 's/.* external \([^ ]*\) (from SwiftUI)$/\1/p' | sort -u > "$out/want"
nm -gUj "$out/SwiftUI.framework/Versions/A/SwiftUI" | sort -u > "$out/have"
comm -23 "$out/want" "$out/have" > "$out/missing"
echo "imports $(wc -l < "$out/want"), missing $(wc -l < "$out/missing")"
test -s "$out/want"
test ! -s "$out/missing" || { cat "$out/missing"; exit 1; }
DYLD_FRAMEWORK_PATH="$out" "$out/window-apple" > "$out/run.out" 2> "$out/run.err" &
pid=$!
sleep 30
alive=0
kill -0 $pid 2>/dev/null && alive=1
kill $pid 2>/dev/null || true
cat "$out/run.out"
grep -v '^objc' "$out/run.err" | head -20
test $alive = 1
grep -q 'ViewRendererVendor: org.pearos.SwiftUI' "$out/run.out"
grep -q '^window up' "$out/run.out"
sh tests/presentation/run.sh "$out"
sh tests/system/run.sh "$out"
sh tests/names/run.sh "$out"
