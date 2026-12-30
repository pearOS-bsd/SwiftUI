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
# The values of the environment keys.  The scene actions are not in the dump until our SwiftUI declares all of them.
grep -vE '"(openWindow|dismissWindow|openSettings|openDocument|newDocument|searchSuggestionsPlacement)"' tests/behaviour/env.swift > "$out/env.swift"
swiftc -swift-version 5 "$out/env.swift" -o "$out/env"
"$out/env" 2>/dev/null | sort -u > "$out/env.apple"
DYLD_FRAMEWORK_PATH="$out" "$out/env" 2> "$out/env.err" | sort -u > "$out/env.ours"
test -s "$out/env.ours" || { grep -v '^objc' "$out/env.err" | tail -3; exit 1; }
echo "environment values that differ:"
diff "$out/env.apple" "$out/env.ours" || true
test ! -e "$out/behaviour.crash"
