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

## @Observable and NSAlert (2026-12-29)

* **Observation.**  A program's `@Observable` classes conform to the system's `Observation.Observable`, and its imports
  (`environment(_:)`, `@Environment(Model.self)`, `@Bindable`) name that protocol.  Ours used OpenObservation, so such
  views never updated.  On Darwin we now link `libswiftObservation`, as Apple's SwiftUI does.  The SPI SwiftUI needs
  (`ObservationTracking`, `_AccessList`) is declared in `upstream/SwiftUI/ObservationSPI` (written from the Apache-2.0
  source).  The thread-specific slot the library fills the access list in is libpthread's reserved key 106
  (`__PTK_FRAMEWORK_SWIFT_KEY6`); `ObservationRegistrar.access` reads `%gs:0x350` (lldb, macOS 26.7.2).
* **NSAlert.**  AppKit links Apple's SwiftUICore, which dlopens SwiftUI.framework (ours), calls
  `SwiftUIGlue2Class` and casts the object to its own `CoreGlue2`; ours was a subclass of ours and the program aborted
  (`Could not cast value of type 'SwiftUI.SwiftUIGlue2' ... to 'SwiftUI.CoreGlue2'`).  `libPearAppleGlue.dylib`
  (`upstream/SwiftUI/AppleGlue`, next to the framework's binary) holds a subclass of Apple's class; our own core looks
  its glue up as `PearSwiftUIGlue2Class`.  It overrides `transformingEquivalentAttributes`, the only member an alert
  calls; any other member of Apple's abstract class still traps.
* **Still Apple's:** `SwiftUIGlueClass` (the first glue, `CoreGlue`) still answers with our class.  Nothing seen so far
  casts it.
* Test: `tests/system/run.sh` (both programs, run unchanged on ours; CI job `unmodified`).  Verified on the Mac VM:
  same window pictures as with Apple's.
* pearOS (private `dv26` VM, current dyld, `tools/swiftui.sh` with the branch's package artifact): both programs
  choose ours; the `@Observable` program's body follows every change, the alert stays up without aborting.  Their
  windows did not show in the screenshots (with Apple's SwiftUI neither), so pictures are not compared there.

## First Apple applications on pearOS (2026-12-29)

Copied from a Mac into the test VM only.

* **QuickTime Player** (34 imports, none missing) runs on our SwiftUI (release from `main`): opens an MP4, the
  controls are drawn as with Apple's, the play button works and the time advances.  The video picture is not drawn,
  with either SwiftUI.
* **Contacts** (238 imports, none missing after `Color(_:bundle:)`): stops with Apple's SwiftUI already, inside
  `+[CNContactStore initialize]` (no contacts daemon; the Objective-C exception then crashes in `_Unwind_RaiseException`).
  Not run on ours; not a SwiftUI matter.

## Names Mac applications import (2026-12-29, `tools/swiftui-app-symbols.py`, macOS 26.7.2 x86_64)

2693 of 3598 names (74.8 %).  Contacts, Photos, Preview and QuickTime Player miss none; Freeform 1, Clock 3 (Catalyst),
System Settings 61 (most of them private API: `PPTTestCase`, `WithCurrentWindowAction`, `PathToken`; also `Window`,
`openWindow`, `ControlGroup`).  "None missing" means the program can load; none of these applications has been run
on ours.

`tests/names` is one program built with Apple's SwiftUI and run unchanged on ours.  Same output for: `searchable`
(toolbar search field, placeholder, typing both ways, submit), `onSubmit` of a text field and of search,
`confirmationDialog` (texts, buttons, action), `inspector` (270 pt column), `NSHostingMenu`, and the environment keys
`defaultMinListRowHeight` (24), `defaultMinListHeaderHeight`, `sidebarRowSize`, `badgeProminence`, `undoManager`,
`isSearching`.

Written and building, behaviour NOT compared with Apple's: `ContentUnavailableView` (layout values are our own),
`TextEditor`, `glassEffect` (NSGlassEffectView), `onScrollGeometryChange` (ScrollView only), `onContinuousHover`,
`ShareLink` (the picker), `navigationSubtitle`, `dismissSearch`, `LazyState2`, the accessibility modifiers added here,
`scrollContentBackground(_: ShapeStyle)`, `MutableCollection.move`.  `inspector` cannot be resized and has no animation.
Symbol effects (`symbolEffect`) load and do nothing.

Fixed on the way: any `TextField` stopped the program (`Appearance.swift`: `systemAccentColor` without CoreUI).

CI of this pass: GitHub's macOS runners were not available for every job, so `unmodified`, `compute`, `lists` and `grid`
of the last commit were run on the macOS VM (x86_64): all pass, `lists` as on main before (53 of 55 scenes identical,
the lazy rows differ).  `linux` and `macos` passed on GitHub.  arm64 was not checked for the last commit.

## SF Symbols and system colours (2026-12-29)

`Image(systemName:)` is found as Apple's SwiftUI finds it: `CoreGlyphs.bundle` (and `CoreGlyphsPrivate`), `CUICatalog`
`namedVectorGlyphWithName:scaleFactor:deviceIdiom:layoutDirection:glyphSize:glyphWeight:glyphPointSize:appearanceName:locale:`,
names, fill variants and aliases from `SFSymbols.framework`.  Layout is the glyph's `contentBounds`, `alignmentRect` and
`baselineOffset`; the pixels are its `alignmentRect` bitmap as a template image.  The calls are made through the
Objective-C runtime (`SystemSymbol.swift`), so the package still links no private framework.

The system colours are the Mac's (`DefaultSystemColorDefinition_Mac`); before, a build without CoreUI used the iPhone's,
and `.primary` was opaque black instead of 85 % black.

`tests/symbols` (macOS 26.7.2 x86_64): sizes and baselines of 16 cases and 16 colours in both schemes equal Apple's; the
ink of each symbol differs by at most 1 pixel row and about 1 % of coverage.  The bordered button (39x25, Apple 39x21)
and the text of a `Label` under `ImageRenderer` are not equal (see `GAPS.md`).

## Behaviour of views and controls (`tests/behaviour`)

`views.swift` holds one case per view or modifier.  The program is compiled against Apple's SwiftUI and run
with both; each case is drawn in a window (`cacheDisplay`) and with `ImageRenderer`, and `compare.py` prints the
size and pixel differences.  `env.swift` compares the values of the environment keys.  Run with
`sh tests/behaviour/run.sh OUT` after `tests/window/run-unmodified.sh OUT`; a crash fails it.

Facts measured on macOS 26.7.2 (x86_64) that the code follows:

- `Color.gradient` (RenderBox `RBColorMakeGradient`, style 2): with y = 0.2126 r + 0.7152 g + 0.0722 b on the
  sRGB-encoded values, mix = 0.2 (y <= 0.25), 0.25 (y <= 0.5), 0.3 (y <= 0.75), else -0.1; s = c + 0.2 (c - y);
  the other colour is s (1 + mix) if mix < 0, else s + (1 - s) mix.  Stops for y <= 0.75: (other, 0), (colour, 0.7);
  otherwise (colour, 0.3), (other, 1).
- A bordered button is as tall as its label plus 1, 3, 4 or 6 points per side (mini, small, regular, large).
- A disabled button's label has one third of the enabled alpha.
- A group box is filled with black (white when dark) at 8/255.

