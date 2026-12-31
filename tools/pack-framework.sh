#!/bin/sh
# Make SwiftUI.framework, under Apple's install name, from the objects of a built program package (macOS only).
# Already compiled programs that import Apple's SwiftUI then load ours with
#   DYLD_FRAMEWORK_PATH=<out-dir> ./program
# usage: pack-framework.sh <package .build/<triple>/<config>> <program target to leave out> <out-dir>
#   e.g. swift build --package-path tests/window/ours
#        sh tools/pack-framework.sh tests/window/ours/.build/x86_64-apple-macosx/debug Window out
# Everything (SwiftUI, SwiftUICore's sources, Compute, OpenRenderBox) goes into the one image: a program built with the
# SDK binds its symbols to "SwiftUI" (the SDK's SwiftUI re-exports SwiftUICore).  Apple's SwiftUICore stays loaded for
# AppKit, so the runtime reports duplicate class names.
set -e
root=$(cd "$(dirname "$0")/.." && pwd)
build=$(cd "$1" && pwd)
program=$2
mkdir -p "$3"
out=$(cd "$3" && pwd)
name=/System/Library/Frameworks/SwiftUI.framework/Versions/A/SwiftUI
grep -v "/$program\\.build/" "$build/$program.product/Objects.LinkFileList" | sed "s/^'//; s/'\$//" > "$out/objects"
F="$out/SwiftUI.framework"
mkdir -p "$F/Versions/A"
# Apple moved SwiftUICore's types out of SwiftUI (@_originallyDefinedIn), so SwiftUI's extensions of them are mangled as
# if in the same module (EnvironmentValuesV7dismiss); ours carry the extension mark (EnvironmentValuesVAAE7dismiss).
# Export both names for one function.
xargs nm -gUj < "$out/objects" | grep '^_' | sort -u > "$out/defined"
sed -n 's/^\(_\$s7SwiftUI[0-9][0-9]*[A-Za-z0-9_]*[VOC]\)AAE\(.*\)$/\1AAE\2 \1\2/p' "$out/defined" |
    awk 'NR==FNR { have[$1]=1; next } !($2 in have) && !seen[$2]++' "$out/defined" - > "$out/aliases"
# And the other way round: Apple declares these in extensions, so their mangled names carry the extension mark where
# ours do not.
env='40materialEffectContainerTintConfiguration|18_systemAccentValue|19_defaultAccentColor|21isLowPowerModeEnabled|24windowBackgroundIsOpaque|20backgroundGroupLevel'
env="$env|31accessibilityPrefersOnOffLabels|16glassColorScheme|10glassFrost|14glassDiffusion|11isIdentical|8override|21materialBackdropProxy"
sed -nE -e 's/^(_\$s7SwiftUI23PlatformColorDefinitionC.*AA0D0V)(11ResolvedHDRV.*)$/\1\2 \1AAE\2/p' \
    -e "s/^(_\\\$s7SwiftUI17EnvironmentValuesV)(($env).*)\$/\1\2 \1AAE\2/p" \
    -e 's/^(_\$s7SwiftUI5ColorV)((09_platformC0|15_settingOpacity|9_adaptive).*)$/\1\2 \1AAE\2/p' \
    -e 's/^(_\$s7SwiftUI13ImageRendererC)((13_proposedSize|7_render|03_cgC0|6_scale).*)$/\1\2 \1AAE\2/p' \
    -e 's/^(_\$s7SwiftUI12_GraphInputsV)((04viewC9HostIdiom|33allowsSolariumInCompatibilityApps).*)$/\1\2 \1AAE\2/p' "$out/defined" >> "$out/aliases"
# Apple declares these types and members in extensions: every name that mentions one carries the extension mark.
# (Color.ResolvedHDR also appears with Color written as a substitution.)  And Apple's name for OpenRenderBox's
# display list class is RBDisplayList: AppKit's drawables name their requirements with it.
awk 'pass == 1 { taken[$1] = 1; next }
    pass == 2 { taken[$2] = 1; next }
    {
        n = $1
        gsub(/V11ResolvedHDRV/, "VAAE11ResolvedHDRV", n)
        gsub(/4FontV8ResolvedV/, "4FontVAAE8ResolvedV", n)
        gsub(/4FontV7default/, "4FontVAAE7default", n)
        gsub(/4FontV7resolve2inAC8ResolvedV/, "4FontVAAE7resolve2inAcAE8ResolvedV", n)
        gsub(/5ColorV10resolveHDR2inAC08ResolvedE0V/, "5ColorV10resolveHDR2inAcAE08ResolvedE0V", n)
        if (n ~ /(16PlatformDrawableP14drawForTesting|23PlatformDrawableContentV4draw)/) gsub(/14ORBDisplayListC/, "13RBDisplayListC", n)
        if (n != $1 && !(n in taken)) { taken[n] = 1; print $1, n }
    }' pass=1 "$out/defined" pass=2 "$out/aliases" pass=3 "$out/defined" > "$out/aliases.ext"
cat "$out/aliases.ext" >> "$out/aliases"
# AttributeGraph's C functions as the cache frameworks import them; Compute names its own IAG*.
ag="$root/tools/attributegraph.exports"
: > "$out/agexports"
while read -r sym; do
    case $sym in ''|'#'*) continue ;; esac
    if grep -qx "_I${sym#_}" "$out/defined"; then
        echo "_I${sym#_} $sym" >> "$out/aliases"
        echo "$sym" >> "$out/agexports"
    fi
done < "$ag"
# -not_for_dyld_shared_cache: the objects carry interposing tuples, which ld refuses for an install name in /System.
# TARGET (for example x86_64-apple-macosx26.0) cross-builds: the links below must not take the host's architecture,
# and libswiftDemangle of the Command Line Tools has only the host's, so the SDK's stub comes first.
lib=
[ -z "$TARGET" ] || lib="-L $(xcrun --show-sdk-path)/usr/lib/swift -runtime-compatibility-version none"
swiftc ${TARGET:+-target "$TARGET"} $lib -emit-library -o "$F/Versions/A/SwiftUI" -module-name SwiftUIPack @"$out/objects" -lc++ \
    -Xlinker -install_name -Xlinker "$name" -Xlinker -current_version -Xlinker 7.5.3 \
    -Xlinker -compatibility_version -Xlinker 1.0 -Xlinker -not_for_dyld_shared_cache \
    -Xlinker -alias_list -Xlinker "$out/aliases" \
    -framework Foundation -framework AppKit -framework CoreGraphics -framework CoreText -framework QuartzCore \
    -framework CoreFoundation -framework ApplicationServices \
    -L "$(xcode-select -p)/usr/lib" -lswiftDemangle -lAccessibility -lMobileGestalt
# what Apple's SwiftUICore (loaded for AppKit) asks of SwiftUI.framework: a separate image, so that its references
# bind to Apple's core and not to ours.  SwiftUICore lets the client named SwiftUI link it.
swiftc ${TARGET:+-target "$TARGET"} -c -O -parse-as-library -module-name PearAppleGlue -I "$root/upstream/SwiftUI/AppleGlue" \
    -o "$out/glue.o" "$root/upstream/SwiftUI/AppleGlue/Glue.swift"
# a bundle: ld takes -client_name only for bundles and programs
clang ${TARGET:+-target "$TARGET"} -bundle -o "$F/Versions/A/libPearAppleGlue.dylib" "$out/glue.o" -isysroot "$(xcrun --show-sdk-path)" \
    -L "$(xcrun --show-sdk-path)/usr/lib/swift" -F "$(xcrun --show-sdk-path)/System/Library/Frameworks" \
    -Wl,-client_name,SwiftUI -framework SwiftUICore -framework Foundation
codesign -f -s - "$F/Versions/A/libPearAppleGlue.dylib"
# AttributeGraph.framework for those imports: AppKit hands graph values from our SwiftUICore to these functions, so
# they must be the same graph.  It goes in only together with ours as SwiftUICore, so it is kept out of <out-dir> itself:
# with DYLD_FRAMEWORK_PATH there, Apple's SwiftUICore would load it too and crash.
A="$out/core/AttributeGraph.framework"
mkdir -p "$A/Versions/A"
echo 'static const int pear_attributegraph __attribute__((used)) = 0;' > "$out/ag.c"
clang ${TARGET:+-target "$TARGET"} -dynamiclib -o "$A/Versions/A/AttributeGraph" "$out/ag.c" -isysroot "$(xcrun --show-sdk-path)" \
    -install_name /System/Library/PrivateFrameworks/AttributeGraph.framework/Versions/A/AttributeGraph \
    -current_version 7.0 -compatibility_version 1.0 -Wl,-not_for_dyld_shared_cache \
    -Wl,-reexport_library,"$F/Versions/A/SwiftUI"
ln -sfh A "$A/Versions/Current"
ln -sf Versions/Current/AttributeGraph "$A/AttributeGraph"
codesign -f -s - "$A/Versions/A/AttributeGraph"
ln -sfh A "$F/Versions/Current"
ln -sf Versions/Current/SwiftUI "$F/SwiftUI"
# the resources of the packages (materials, strings) where Bundle(identifier: "org.pearos.SwiftUI") finds them
mkdir -p "$F/Versions/A/Resources"
for b in "$build"/SwiftUI_*.bundle; do
    [ -d "$b" ] || continue
    if [ -d "$b/Contents/Resources" ]; then cp -R "$b/Contents/Resources/." "$F/Versions/A/Resources/"
    else cp -R "$b/." "$F/Versions/A/Resources/"; fi
done
rm -f "$F/Versions/A/Resources/Info.plist"
cat > "$F/Versions/A/Resources/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleExecutable</key><string>SwiftUI</string>
	<key>CFBundleIdentifier</key><string>org.pearos.SwiftUI</string>
	<key>CFBundleName</key><string>SwiftUI</string>
	<key>CFBundlePackageType</key><string>FMWK</string>
	<key>CFBundleShortVersionString</key><string>7.5.3</string>
	<key>CFBundleVersion</key><string>7.5.3</string>
</dict>
</plist>
PLIST
ln -sf Versions/Current/Resources "$F/Resources"
codesign -f -s - "$F"
echo "$F"
