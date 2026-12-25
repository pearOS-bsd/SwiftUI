#!/bin/sh
# Coverage by name, whole framework (macOS only): how many of the exports of the system SwiftUI + SwiftUICore does our build export?
# usage: swiftui-exports-total.sh OURS.dylib|OURS.o ...
# Prints counts only (Apple's list is never written to a file that leaves the machine).  Our modules carry Apple's
# ABI module name (SwiftUI), so names are compared as they are; a present name can still differ in behaviour.
set -e
tmp="$(mktemp -d)"
F=/System/Library/Frameworks
for lib in $F/SwiftUI.framework/SwiftUI $F/SwiftUICore.framework/SwiftUICore; do dyld_info -exports "$lib" | awk 'NF {print $NF}'; done | grep '^_' | sort -u > "$tmp/real"
for lib in "$@"; do nm -gUj "$lib"; done | grep '^_' | sort -u > "$tmp/ours"
real=$(wc -l < "$tmp/real" | tr -d ' '); have=$(comm -12 "$tmp/real" "$tmp/ours" | wc -l | tr -d ' ')
echo "system SwiftUI + SwiftUICore export $real names; ours define $have of them ($((have * 100 / real)) %)"
rm -rf "$tmp"
