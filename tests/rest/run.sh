#!/bin/sh
# tests/rest against Apple's SwiftUI.  macOS 26 with a window session.
# usage (from the repository root, after tests/window/run-unmodified.sh OUT): sh tests/rest/run.sh OUT
# The programs compiled against Apple's SwiftUI are run unchanged on ours; the two outputs must be equal.
set -e
out=$(cd "$1" && pwd)
nm -gUj "$out/SwiftUI.framework/Versions/A/SwiftUI" | sort -u > "$out/have"
fail=0

check() { # name, source, extra swiftc flags
    swiftc -swift-version 5 -O $3 "$2" -o "$out/$1"
    nm -um "$out/$1" | sed -n 's/.* external \([^ ]*\) (from SwiftUI)$/\1/p' | sort -u > "$out/$1.want"
    comm -23 "$out/$1.want" "$out/have" > "$out/$1.missing"
    echo "$1: imports $(wc -l < "$out/$1.want"), missing $(wc -l < "$out/$1.missing")"
    "$out/$1" -ApplePersistenceIgnoreState YES > "$out/$1.apple" 2> "$out/$1.apple.err" || true
    cat "$out/$1.apple"
    test ! -s "$out/$1.missing" || { cat "$out/$1.missing"; fail=1; return; }
    DYLD_FRAMEWORK_PATH="$out" "$out/$1" -ApplePersistenceIgnoreState YES > "$out/$1.ours" 2> "$out/$1.ours.err" || true
    # the vendor line is printed by our test support only
    grep -v '^SwiftUI ViewRendererVendor' "$out/$1.ours" | diff "$out/$1.apple" - ||
        { grep -v '^objc' "$out/$1.ours.err" | head -20; fail=1; return; }
    echo "$1: same as Apple's"
}

check rest tests/rest/main.swift ""
check rest-scenes tests/rest/scenes.swift -parse-as-library
check rest-apps tests/rest/apps.swift ""
test $fail = 0
