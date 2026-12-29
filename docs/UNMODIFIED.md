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

## pearOS (FreeBSD)

Private VM from `dv26.iso` + `cache7.img`, darwinator, GL path (2026-12-29).  The same `window-apple` file and the same
packed framework as on the Mac.

| check | result |
|---|---|
| Apple's SwiftUI (reference) | window drawn |
| ours, `DYLD_FRAMEWORK_PATH` | loaded (`ViewRendererVendor: org.pearos.SwiftUI`), window drawn, same layout as the reference in the screenshots |
| 3 VNC clicks, 8 s apart | 3 actions, the text shows "Clicks: 3" |
| start-up | slow: between 40 s and 2 min to "window up" with Apple's; ours was seen up after 150 s |

It needed a change to the test VM that pearOS itself still needs a fix for:

* pearOS installs FreeBSD (ELF) binaries at Apple's framework paths (AppKit, Foundation, CoreFoundation and others).
  With any `DYLD_FRAMEWORK_PATH` or `DYLD_INSERT_LIBRARIES`, dyld looks at the disk first, finds the ELF file and stops:
  `tried: '.../AppKit.framework/Versions/C/AppKit' (slice is not valid mach-o file)`.  In the private VM these files were
  renamed (`*.elf-aside`) before the run.  A Mac has no file there.
* Without a `DYLD_*` variable, putting ours at `/System/Library/Frameworks/SwiftUI.framework/Versions/A/SwiftUI` does
  not work either: the copy in the shared cache is still used.  So making ours the system's SwiftUI is not solved.

## Sheet, alert and the binary interface (2026-12-29)

`tests/presentation` (run by `tests/window/run-unmodified.sh`) found three things a program compiled against Apple's
SwiftUI needs:

* **Frozen types.**  `Binding` was not `@frozen` in ours.  Apple's is, so the program passes its three fields
  separately while ours took one pointer: the first call with a `Binding` argument crashed.  `tools/frozen-check.py`
  lists types Apple declares `@frozen` and ours does not (it matches by short name, so nested `ID`, `Content`, `Value`
  types in its output still need a look).
* **Names of extensions.**  Apple moved SwiftUICore's types out of SwiftUI (`@_originallyDefinedIn`), so SwiftUI's
  extensions of them are mangled as same-module (`EnvironmentValuesV7dismiss`); ours carry the extension mark
  (`VAAE`).  `tools/pack-framework.sh` exports both names (2213 aliases).
* **Apple's SwiftUICore next to ours.**  AppKit's `NSAlert` is drawn by Apple's SwiftUICore, which looks up
  `SwiftUIGlue2` in SwiftUI and aborts with ours (`Could not cast value of type 'SwiftUI.SwiftUIGlue2' to
  'SwiftUI.CoreGlue2'`).  So a program that shows an alert cannot run on ours while Apple's SwiftUICore is loaded.
  Open.  The sheet runs unchanged; alert and sheet are compared with ours built from source.

`View.sheet` is a window sheet with an `NSHostingController`, `View.alert` an `NSAlert`.  Not written:
`confirmationDialog`, presentation detents, `interactiveDismissDisabled` on macOS sheets.
