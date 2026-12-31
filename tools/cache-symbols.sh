#!/bin/sh
# On an x86_64 Mac: cache-symbols.sh OURS FRAMEWORK-BINARY...
# Prints, for each framework of the dyld shared cache, the SwiftUI symbols it uses that OURS (our built SwiftUI
# binary) does not export.  A program that loads such a framework dies on one of them (0xBAD4007).
#   sh tools/cache-symbols.sh out/SwiftUI.framework/Versions/A/SwiftUI \
#       /System/Library/PrivateFrameworks/MagnifierSupport.framework/Versions/A/MagnifierSupport
set -eu
[ $# -ge 2 ] || { echo "usage: $0 OURS FRAMEWORK-BINARY..." >&2; exit 2; }
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -f "$work/cache-symbols" "$work/apple" "$work/ours" "$work/used"; rmdir "$work"' EXIT
ours=$1
shift
clang -O2 -o "$work/cache-symbols" "$here/cache-symbols.c"
dyld_info -exports /System/Library/Frameworks/SwiftUI.framework/Versions/A/SwiftUI | awk '{print $NF}' | grep '^_' > "$work/apple"
nm -gjU "$ours" | sort -u > "$work/ours"
for f in "$@"; do
	"$work/cache-symbols" "$work/apple" "$f" | sort -u > "$work/used"
	echo "== $(basename "$f"): uses $(wc -l < "$work/used" | tr -d ' '), missing $(comm -23 "$work/used" "$work/ours" | wc -l | tr -d ' ')"
	comm -23 "$work/used" "$work/ours" | xcrun swift-demangle
done
