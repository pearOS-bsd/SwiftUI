#!/bin/sh
# The archive the pearOS image installs (iso tools/swiftui.sh): our SwiftUI.framework and its licences (macOS only).
# usage (from the repository root): sh tools/package-framework.sh OUT-DIR      -> OUT-DIR/swiftui-x86_64.tar.gz
# CONFIG=debug builds without optimisation; J=<n> limits the parallel build jobs.
set -e
mkdir -p "$1"
out=$(cd "$1" && pwd)
config=${CONFIG:-release}
export SWIFTUI_OPENATTRIBUTESHIMS_COMPUTE=1
swift build --package-path tests/window/ours -c "$config" ${J:+-j "$J"}
build=$(swift build --package-path tests/window/ours -c "$config" --show-bin-path)
rm -rf "$out/SwiftUI.framework" "$out/licenses"
sh tools/pack-framework.sh "$build" Window "$out"
strip -x "$out/SwiftUI.framework/Versions/A/SwiftUI"
codesign -f -s - "$out/SwiftUI.framework"
mkdir -p "$out/licenses"
cp LICENSE "$out/licenses/LICENSE"
cp NOTICE "$out/licenses/NOTICE"
cp upstream/PROVENANCE.md "$out/licenses/PROVENANCE.md"
for d in Compute OpenAttributeGraph OpenCombine OpenCoreGraphics OpenObservation OpenRenderBox SwiftUI; do
    cp "upstream/$d/LICENSE" "$out/licenses/LICENSE.$d"
done
tar -C "$out" -czf "$out/swiftui-x86_64.tar.gz" SwiftUI.framework licenses
ls -l "$out/swiftui-x86_64.tar.gz" "$out/SwiftUI.framework/Versions/A/SwiftUI"
