#!/bin/sh
# Coverage by name, whole framework (macOS only): how many of the exports of the system SwiftUI + SwiftUICore does a built OpenSwiftUI export?
# usage: swiftui-exports-total.sh libOpenSwiftUI.dylib [libOpenSwiftUICore.dylib]
# Prints counts only (Apple's list is never written to a file that leaves the machine).  Names are compared after the
# module name is normalised; a present name can still differ in layout and behaviour.
set -e
tmp="$(mktemp -d)"
F=/System/Library/Frameworks
for lib in $F/SwiftUI.framework/SwiftUI $F/SwiftUICore.framework/SwiftUICore; do dyld_info -exports "$lib" | awk 'NF {print $NF}'; done | sort -u > "$tmp/real"
for lib in "$@"; do dyld_info -exports "$lib" | awk 'NF {print $NF}'; done \
  | sed -e 's/15OpenSwiftUICore/7SwiftUI/g' -e 's/11OpenSwiftUI/7SwiftUI/g' -e 's/OpenSwiftUICore/SwiftUI/g' -e 's/OpenSwiftUI/SwiftUI/g' | sort -u > "$tmp/ours"
real=$(wc -l < "$tmp/real" | tr -d ' '); have=$(comm -12 "$tmp/real" "$tmp/ours" | wc -l | tr -d ' ')
echo "system SwiftUI + SwiftUICore export $real names; OpenSwiftUI exports $have of them ($((have * 100 / real)) %)"
rm -rf "$tmp"
