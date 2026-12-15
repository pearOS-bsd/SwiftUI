#!/bin/sh
# Inventory step: which SwiftUI symbols does a built Mach-O program import?  (works with nm on macOS, llvm-nm on Linux)
# usage: swiftui-imports.sh <mach-o> > imports.txt
# The list is made of names the program itself imports (our own program); Apple's complete export list is never written down.
set -e
NM=nm; command -v llvm-nm >/dev/null 2>&1 && NM=llvm-nm
"$NM" -u "$1" | awk '$NF ~ /\$s7SwiftUI/ {print $NF}' | sort -u
