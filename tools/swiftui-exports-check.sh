#!/bin/sh
# Coverage step (macOS only): of the symbols a program imports from SwiftUI, how many does our build define?
# usage: swiftui-exports-check.sh imports.txt OURS.dylib|OURS.o ...
# Prints the counts and the missing names of the program's imports; Apple's full export list is never printed.
set -e
imports="$1"; shift
tmp="$(mktemp -d)"
for lib in "$@"; do nm -gUj "$lib"; done | sort -u > "$tmp/ours"
sort -u "$imports" > "$tmp/want"
total=$(wc -l < "$tmp/want" | tr -d ' ')
have=$(comm -12 "$tmp/want" "$tmp/ours" | wc -l | tr -d ' ')
echo "program imports $total SwiftUI symbols; ours define $have of them"
echo "missing:"; comm -23 "$tmp/want" "$tmp/ours" | head -300
rm -rf "$tmp"
