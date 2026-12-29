# Unmodified programs on our SwiftUI

First run of a program compiled against Apple's SwiftUI with ours (2026-12-29, macOS 26.7.2 x86_64, Swift 6.3.3).

## The program

`tests/window/ours/Sources/main.swift` built with `swiftc -O` against the SDK: `NSHostingView` with `Text`, `Button`,
`ForEach` of `HStack` rows, an `ObservableObject`.  It imports 46 symbols, all bound to
`/System/Library/Frameworks/SwiftUI.framework/Versions/A/SwiftUI` (the SDK's SwiftUI re-exports SwiftUICore, so also the
core names are bound there).

## How ours is loaded

`tools/pack-framework.sh` links the objects of a package build (SwiftUI, SwiftUICore's sources, Compute, OpenRenderBox)
into `SwiftUI.framework/Versions/A/SwiftUI` with Apple's install name.  `DYLD_FRAMEWORK_PATH=<dir> ./program` makes dyld
use it instead of the one in the shared cache.  The program file is not changed.

## Result on macOS

| check | result |
|---|---|
| imported symbols missing from ours | 0 of 46 |
| loaded image | ours (`ViewRendererVendor: org.pearos.SwiftUI`) |
| window: text, button, three rows | drawn; the button label and "Clicks:" sit 1 pt lower than with Apple's |
| 8 clicks, 4 s apart | 8 actions, the same as with Apple's |
| clicks while the VM was heavily loaded | some were dropped (debug build of ours; Apple's not measured under the same load) |

## Limits

* Apple's `SwiftUICore` stays loaded, because AppKit links it.  The Objective-C runtime reports the classes that both
  images define.  A `SwiftUICore` of ours under Apple's name would replace it for AppKit too; AppKit's imports from it
  have not been measured (`dyld_info -imports` gives nothing for images in the shared cache).
* Only programs whose imports we have can load.  The system applications still miss names (see `GAPS.md`).
* The packed image is a debug build (release builds crash the compiler).
* The build that was run was linked from the objects of `tests/probe-lists/ours` of the same day's `main` plus another
  branch's work in progress; `tests/window/run-unmodified.sh` (and its CI job) has not run yet.

## pearOS (FreeBSD): ours as the system's SwiftUI, no DYLD variable (2026-12-29)

pearOS' dyld gives a program ours when it defines every non-weak name the program imports from SwiftUI (dyld repository,
`docs/SYSTEM-SWIFTUI.md`).  Ours is `/usr/local/lib/pear-swiftui/SwiftUI.framework`, built by
`.github/workflows/package.yml` (`tools/package-framework.sh`, release build, 22.9 MB) and installed by the iso repository
(`tools/swiftui.sh`).  Other programs keep the shared cache's.

Checked on a private VM booted from `dv26.iso` with the cache disk.  That image is older than these changes, so the VM got
by hand what the next one does at boot: the new dyld as `/usr/lib/dyld`, the ELF stand-ins moved out of `/System/Library`
(`hide_elf` of iso `wsbsd_macdeps`, already in iso) and the framework put into `/usr/local/lib` through unionfs.

| check | result |
|---|---|
| `window-apple` (compiled against Apple's SwiftUI), no `DYLD_*` variable | ours mapped, window drawn |
| 3 VNC clicks | "Clicks: 3" |
| `tests/probe` built against Apple's SwiftUI: ours against Apple's | 5 of 5 scenes identical (frames; pixels within 1/255) |
| a framework without the names in ours' place | dyld keeps Apple's ("ours lacks 118 imported names"), the program runs |
| seconds to "window up", 3 runs | ours 3.1, 3.2, 3.2; Apple's 2.3, 2.1, 2.4 |

pearOS used to install FreeBSD (ELF) binaries at Apple's framework paths, which stops dyld as soon as files on disk are
looked at ("slice is not valid mach-o file").  Apple's dyld has no special case for that (a Mac has no file there), so dyld
is unchanged in that respect: the boot moves them away (`hide_elf`).

Not done: no ISO was built; no Apple system application is on the cache disk, so none was run; a framework embedded in an
application is not examined before the choice is made.
