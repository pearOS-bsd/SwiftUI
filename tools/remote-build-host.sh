#!/bin/sh
# The Mac side of tools/remote-build.sh: builds the x86_64 SwiftUI.framework of one synced source tree, on an Apple
# silicon or Intel Mac, keeping everything it writes (caches, temporary files, build products) under WORKDIR.
# usage: sh tools/remote-build-host.sh WORKDIR NAME       sources in WORKDIR/src/NAME
# SDK=26.5 picks the Command Line Tools SDK, J=4 the parallel jobs, MIN_FREE_GB=8 the space that must stay free.
set -e
w=$(cd "$1" && pwd)
name=$2
src="$w/src/$name"

free=$(df -g "$w" | awk 'NR==2 { print $4 }')
if [ "$free" -le "${MIN_FREE_GB:-8}" ]; then
    echo "only $free GB free, ${MIN_FREE_GB:-8} must stay free" >&2
    exit 1
fi

mkdir -p "$w/home" "$w/tmp" "$w/cache/modules" "$w/scratch/$name" "$w/out/$name" "$w/log"
export HOME="$w/home" TMPDIR="$w/tmp"
export CLANG_MODULE_CACHE_PATH="$w/cache/modules" SWIFT_MODULECACHE_PATH="$w/cache/modules"
export SDKROOT="/Library/Developer/CommandLineTools/SDKs/MacOSX${SDK:-26.5}.sdk"
export TARGET=x86_64-apple-macosx26.0
export J="${J:-4}"
# Swift 6.4 builds with Swift Build by default; pack-framework.sh reads the layout of the native build system.
# No back-deployment libraries: those of the Command Line Tools 27 have no x86_64 slice, and macOS 26 needs none.
export SWIFT_BUILD_FLAGS="--arch x86_64 --build-system native --scratch-path $w/scratch/$name \
--cache-path $w/cache/swiftpm --config-path $w/cache/config --security-path $w/cache/security \
-Xswiftc -runtime-compatibility-version -Xswiftc none"

cd "$src"
swift --version
echo "SDK: $SDKROOT, jobs: $J"
start=$(date +%s)
sh tools/package-framework.sh "$w/out/$name"
echo "build and pack: $(($(date +%s) - start)) s"
du -sh "$w"
df -h "$w" | tail -1
