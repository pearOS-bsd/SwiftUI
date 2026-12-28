#!/bin/sh
# On a Mac: build and run the grid layout comparison (no Xcode needed, Command Line Tools are enough).
# usage: tests/grid/build.sh [build-dir] [case-name]
set -eu
here=$(cd "$(dirname "$0")" && pwd)
src=$here/../../upstream/SwiftUI/Sources/SwiftUI/Layout/Grid
out=${1:-/tmp/swiftui-grid}
mkdir -p "$out"
# perl, not sed: the sed of macOS has no \b
rename() {
    perl -pe 's/^public import SwiftUICore$/import SwiftUI/; s/^(\@available|\@frozen|\s*\@inlinable).*\n//;
        s/\b(Lazy[VH]Grid|LazyGrid[A-Za-z]*|Grid[A-Za-z]*)\b/X$1/g;
        s/\bgrid(Cell[A-Za-z]*|ColumnAlignment)\(/xgrid$1(/g;
        s/func cases\(\)/func xcases()/; s/public //g' "$1" > "$2"
}
rename "$src/GridLayout.swift" "$out/XGridLayout.swift"
rename "$src/LazyGridLayout.swift" "$out/XLazyGridLayout.swift"
rename "$here/Cases.swift" "$out/XCases.swift"
# the shared helpers of Cases.swift must exist only once
sed -i.bak -E -e '/^func (box|flex|words)\(/d' "$out/XCases.swift"
swiftc -O -swift-version 5 -o "$out/gridtest" "$here/main.swift" "$here/Cases.swift" "$here/Shim.swift" \
    "$out/XGridLayout.swift" "$out/XLazyGridLayout.swift" "$out/XCases.swift"
shift $(( $# > 0 ? 1 : 0 ))
"$out/gridtest" "$@"
