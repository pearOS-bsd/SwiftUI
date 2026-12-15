#!/bin/sh
# Inventory step: which SwiftUI / SwiftUICore symbols does a built program import?  (macOS only)
# usage: swiftui-imports.sh <mach-o> > imports.txt ; counts go to stderr.
# Only names the program itself imports are listed (they come from our own program); the list of everything Apple exports is never written down.
set -e
dyld_info -imports "$1" | awk '/SwiftUI/ && /\$s/ {print $NF}' | sort -u > /dev/stdout
