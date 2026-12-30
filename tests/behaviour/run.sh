#!/bin/sh
# tests/behaviour: the same views with Apple's SwiftUI and with ours, one process per case.  macOS.
# usage (from the repository root, after tests/window/run-unmodified.sh OUT): sh tests/behaviour/run.sh OUT
# The program is compiled against Apple's SwiftUI and run unchanged on ours.  A case that crashes on ours
# fails the test; sizes and pixel differences are printed as findings.
set -e
out=$(cd "$1" && pwd)
mkdir -p "$out/behaviour-apple" "$out/behaviour-ours"
swiftc -swift-version 5 -O tests/behaviour/views.swift tests/behaviour/main.swift -o "$out/behaviour"
rm -f "$out/behaviour.apple.txt" "$out/behaviour.ours.txt" "$out/behaviour.crash"
"$out/behaviour" "$out/behaviour-apple" > "$out/behaviour.apple.txt" 2> "$out/behaviour.err"
for n in $(sed -n 's/^    ("\([^"]*\)", .*/\1/p' tests/behaviour/views.swift); do
    DYLD_FRAMEWORK_PATH="$out" "$out/behaviour" "$out/behaviour-ours" "$n" >> "$out/behaviour.ours.txt" 2> "$out/behaviour.err" ||
        { echo "$n" >> "$out/behaviour.crash"; echo "== $n"; grep -v -e '^objc' -e RGFX "$out/behaviour.err" | tail -3; }
done
python3 tests/behaviour/compare.py "$out/behaviour-apple" "$out/behaviour-ours" "$out/behaviour.apple.txt" "$out/behaviour.ours.txt"
test ! -e "$out/behaviour.crash"
