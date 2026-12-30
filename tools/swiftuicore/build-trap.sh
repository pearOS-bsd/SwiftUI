# On a Mac, in a directory with trap.s (gen.py), trap.c and our SwiftUI.framework: a SwiftUICore.framework that
# re-exports ours and defines the missing names.  Put both frameworks in /usr/local/lib/pear-swiftui of a test system.
set -e
mkdir -p SwiftUICore.framework/Versions/A
clang -dynamiclib -target x86_64-apple-macos26.0 -o SwiftUICore.framework/Versions/A/SwiftUICore trap.s trap.c \
  -install_name /System/Library/Frameworks/SwiftUICore.framework/Versions/A/SwiftUICore -current_version 7.5.3 -compatibility_version 1.0 \
  -Wl,-not_for_dyld_shared_cache -L"$(xcrun --show-sdk-path)/usr/lib/swift" -lswiftCore \
  -Wl,-reexport_library,SwiftUI.framework/Versions/A/SwiftUI
codesign -f -s - SwiftUICore.framework/Versions/A/SwiftUICore
