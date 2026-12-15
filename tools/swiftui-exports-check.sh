#!/bin/sh
# Coverage step (macOS only): of the symbols a program imports from SwiftUI, how many does a built OpenSwiftUI export?
# usage: swiftui-exports-check.sh imports.txt libOpenSwiftUI.dylib [libOpenSwiftUICore.dylib]
# Names are compared after the module name is normalised (OpenSwiftUICore / OpenSwiftUI -> SwiftUI) and, as
# on Apple's side, the Swift symbols of SwiftUICore live under the module name SwiftUI.
# Prints the counts and the missing names of the program's imports; Apple's full export list is never printed.
set -e
imports="$1"; shift
tmp="$(mktemp -d)"
for lib in "$@"; do dyld_info -exports "$lib" | awk '{print $NF}'; done | sed -e 's/15OpenSwiftUICore/7SwiftUI/g' -e 's/11OpenSwiftUI/7SwiftUI/g' -e 's/OpenSwiftUICore/SwiftUI/g' -e 's/OpenSwiftUI/SwiftUI/g' | sort -u > "$tmp/ours"
sort -u "$imports" > "$tmp/want"
total=$(wc -l < "$tmp/want" | tr -d ' ')
have=$(comm -12 "$tmp/want" "$tmp/ours" | wc -l | tr -d ' ')
echo "program imports $total SwiftUI symbols; OpenSwiftUI exports $have of them"
echo "missing:"; comm -23 "$tmp/want" "$tmp/ours" | head -300
rm -rf "$tmp"
