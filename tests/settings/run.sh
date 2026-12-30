#!/bin/sh
# tests/settings: names System Settings imports.  The program is built against Apple's SwiftUI (with spi.swift added to
# a copy of the SDK's interface for the private names) and run twice, on Apple's and unchanged on ours.
# macOS with a window session.  usage (from the repository root): sh tests/settings/run.sh DIR-WITH-OUR-SwiftUI.framework
set -e
out=$(cd "$1" && pwd)
sdk=$(xcrun --show-sdk-path)
mod="$out/spi/SwiftUI.swiftmodule"
mkdir -p "$mod"
for i in "$sdk"/System/Library/Frameworks/SwiftUI.framework/Modules/SwiftUI.swiftmodule/*apple-macos.swiftinterface; do
    cat "$i" tests/settings/spi.swift > "$mod/$(basename "$i")"
done
swiftc -swift-version 5 -target x86_64-apple-macos15.0 -parse-as-library -I "$out/spi" -o "$out/settings" tests/settings/main.swift
nm -um "$out/settings" | sed -n 's/.* external \([^ ]*\) (from SwiftUI)$/\1/p' | sort -u > "$out/settings.want"
nm -gUj "$out/SwiftUI.framework/Versions/A/SwiftUI" | sort -u > "$out/have"
comm -23 "$out/settings.want" "$out/have" > "$out/settings.missing"
echo "imports $(wc -l < "$out/settings.want"), missing $(wc -l < "$out/settings.missing")"
test ! -s "$out/settings.missing" || { cat "$out/settings.missing"; exit 1; }
# Both programs click and type in a real window: on a busy machine a step can come late (Apple's too).  Run the pair up
# to three times; it passes when one run of ours says what Apple's run just before it said.
# the steps wait three times as long: a runner under load delivers clicks and focus changes late
export SETTINGS_SLOW="${SETTINGS_SLOW:-3}"
for attempt in 1 2 3
do
    "$out/settings" > "$out/settings.apple" 2> "$out/settings.apple.err" ||
        { tail -20 "$out/settings.apple.err"; echo "FAIL apple"; exit 1; }
    DYLD_FRAMEWORK_PATH="$out" "$out/settings" > "$out/settings.ours" 2> "$out/settings.ours.err" ||
        { cat "$out/settings.ours"; grep -v '^objc' "$out/settings.ours.err" | head -20; echo "FAIL ours"; exit 1; }
    echo "--- ours against Apple's (run $attempt)"
    if grep -v ViewRendererVendor "$out/settings.ours" | diff "$out/settings.apple" -
    then
        cat "$out/settings.apple"
        echo "settings: same as Apple's"
        exit 0
    fi
done
echo "FAIL: not the same as Apple's"
exit 1
