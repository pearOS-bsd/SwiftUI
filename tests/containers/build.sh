#!/bin/sh
# On a Mac with a login session: the pearOS container views (TabView, navigation, Table) next to
# Apple's, both on Apple's SwiftUI and AppKit.  usage: tests/containers/build.sh [build-dir]
set -eu
here=$(cd "$(dirname "$0")" && pwd)
out=${1:-/tmp/swiftui-containers}
mkdir -p "$out"
python3 "$here/copies.py" "$here/../.." "$out"
swiftc -swift-version 5 -o "$out/containers" "$here/main.swift" "$here/Cases.swift" "$out"/X*.swift "$out/stubs.swift"
"$out/containers"
