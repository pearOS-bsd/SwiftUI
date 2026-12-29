#!/bin/sh
# View.alert and View.sheet against Apple's SwiftUI.  macOS with a window session.
# usage (from the repository root, after tests/window/run-unmodified.sh OUT): sh tests/presentation/run.sh OUT
#
# 1. the program compiled against Apple's SwiftUI, run unchanged on ours: the sheet only.  NSAlert is drawn by
#    Apple's SwiftUICore, which needs Apple's SwiftUI and aborts when ours replaces it (SwiftUIGlue2).
# 2. the same file built against our SwiftUI: alert and sheet.
set -e
out=$(cd "$1" && pwd)
# SCRATCH: build folder of another of our test packages, to reuse its SwiftUI (absolute path)
scratch=${SCRATCH:-$PWD/tests/presentation/.build}
swiftc -O tests/presentation/main.swift -o "$out/presentation"
nm -um "$out/presentation" | sed -n 's/.* external \([^ ]*\) (from SwiftUI)$/\1/p' | sort -u > "$out/presentation.want"
nm -gUj "$out/SwiftUI.framework/Versions/A/SwiftUI" | sort -u > "$out/have"
comm -23 "$out/presentation.want" "$out/have" > "$out/presentation.missing"
echo "imports $(wc -l < "$out/presentation.want"), missing $(wc -l < "$out/presentation.missing")"
"$out/presentation" > "$out/presentation.apple" 2> "$out/presentation.apple.err"
cat "$out/presentation.apple"
test ! -s "$out/presentation.missing" || { cat "$out/presentation.missing"; exit 1; }

"$out/presentation" sheet > "$out/sheet.apple" 2> "$out/sheet.apple.err"
DYLD_FRAMEWORK_PATH="$out" "$out/presentation" sheet > "$out/sheet.ours" 2> "$out/sheet.ours.err" ||
    { grep -v '^objc' "$out/sheet.ours.err" | head -20; exit 1; }
grep -v ViewRendererVendor "$out/sheet.ours" | diff "$out/sheet.apple" -
echo "sheet, unchanged program: same as Apple's"

swift build --package-path tests/presentation --scratch-path "$scratch"
"$(swift build --package-path tests/presentation --scratch-path "$scratch" --show-bin-path)/Presentation" \
    > "$out/presentation.ours" 2> "$out/presentation.ours.err" ||
    { grep -v '^objc' "$out/presentation.ours.err" | head -20; exit 1; }
grep -v ViewRendererVendor "$out/presentation.ours" | diff "$out/presentation.apple" -
echo "alert and sheet, built against ours: same as Apple's"
