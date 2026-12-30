#!/bin/sh
# tests/effects: drawing and pointer behaviour.  The program is built against Apple's SwiftUI and each section is run
# on Apple's and unchanged on ours; the two outputs are printed and compared.  macOS with a window session (it moves
# the real pointer).  usage (from the repository root): sh tests/effects/run.sh DIR-WITH-OUR-SwiftUI.framework [section...]
set -e
out=$(cd "$1" && pwd)
shift
[ $# -gt 0 ] || set -- text glass "split automatic" "split balanced" "split prominentDetail" tokens drag export pinch swipe commands
sdk=$(xcrun --show-sdk-path)
mod="$out/spi/SwiftUI.swiftmodule"
mkdir -p "$mod" "$out/shots/apple" "$out/shots/ours"
for i in "$sdk"/System/Library/Frameworks/SwiftUI.framework/Modules/SwiftUI.swiftmodule/*apple-macos.swiftinterface; do
    cat "$i" tests/effects/spi.swift > "$mod/$(basename "$i")"
done
swiftc -swift-version 5 -target x86_64-apple-macos26.0 -parse-as-library -I "$out/spi" -o "$out/effects" tests/effects/main.swift
nm -um "$out/effects" | sed -n 's/.* external \([^ ]*\) (from SwiftUI)$/\1/p' | sort -u > "$out/effects.want"
nm -gUj "$out/SwiftUI.framework/Versions/A/SwiftUI" | sort -u > "$out/have"
comm -23 "$out/effects.want" "$out/have" > "$out/effects.missing"
echo "imports $(wc -l < "$out/effects.want"), missing $(wc -l < "$out/effects.missing")"
test ! -s "$out/effects.missing" || { cat "$out/effects.missing"; exit 1; }
fail=0
for one
do
    # what an earlier run left (window frames, a hidden sidebar)
    defaults delete effects > /dev/null 2>&1 || true
    name=$(echo "$one" | tr ' ' '-')
    EFFECTS_SECTION="$one" EFFECTS_SHOTS="$out/shots/apple" "$out/effects" -ApplePersistenceIgnoreState YES > "$out/$name.apple" 2> "$out/$name.apple.err" || true
    defaults delete effects > /dev/null 2>&1 || true
    DYLD_FRAMEWORK_PATH="$out" PEAR_TRACE_PINCH=1 EFFECTS_SECTION="$one" EFFECTS_SHOTS="$out/shots/ours" "$out/effects" -ApplePersistenceIgnoreState YES > "$out/$name.ours" 2> "$out/$name.ours.err" || true
    echo "=== $one: Apple's"
    cat "$out/$name.apple"
    if grep -v ViewRendererVendor "$out/$name.ours" | diff "$out/$name.apple" - > "$out/$name.diff"
    then
        echo "=== $one: same"
    else
        echo "=== $one: DIFFERENT"
        cat "$out/$name.diff"
        grep -v '^objc' "$out/$name.ours.err" | head -10
        fail=1
    fi
done
test $fail = 0
