# SwiftUICore from ours

The goal (owner, 2026-12-30): no Apple SwiftUICore in any process.  The shared cache's AppKit, DesignLibrary and other
frameworks take names from it.  Until ours has all the names they use, with the same type layouts, the cache keeps
Apple's (dyld repository, `docs/SYSTEM-SWIFTUI.md`).

## Measuring

Names used by the cache's images and not exported by ours (macOS 26.7.2 x86_64, release `swiftui-framework` of
2026-12-30, commit 3962f4a):

| client | missing |
|---|---|
| AppKit | 247 |
| DesignLibrary | 306 |
| AppKit and DesignLibrary together | 518 |
| every image of the cache (also ones pearOS never loads) | 4546 (3008 code, 1538 data) |

With `Solarium` added (below) AppKit misses 238, DesignLibrary 290, 501 together.

A present name does not prove the same ABI.  Classes that AppKit subclasses, protocols it conforms to and `@frozen`
types also need Apple's layout.  Only running the program shows that.

## Finding what a program really uses

`tools/swiftuicore/` (needs a copy of the Mac's dyld cache, never committed):

1. `ipsw dyld patches <cache> -i <SwiftUICore>` into `patches.txt`, the same for SwiftUI into `patchesui.txt`.
2. `gap.py OURS` writes `gap.json`: every missing name, code or data, and the images that use it.
3. `gen.py gap.json > trap.s`, then on a Mac `build-trap.sh`: a SwiftUICore.framework that re-exports ours and defines
   each missing name.  A call writes `PEARMISSING <name>` and returns zeros.
4. In a test system put both frameworks in `/usr/local/lib/pear-swiftui` (dyld's search path overrides the cache) and
   start the program with `crash.c` inserted (`DYLD_INSERT_LIBRARIES`), which prints the faulting address.
5. `fields.py` reads case and field names from the reflection metadata; Zword decompiles the functions.

## TextEdit's launch, in order

The list grows one step at a time, because a trapped type metadata accessor cannot give a type with the right layout.

| step | caller | names |
|---|---|---|
| 1 | `+[_NSSolarium isEnabled]` (`NSSolariumEnabled`, from `NSAppearance`) | `Solarium.EnablementIdiom`, `Solarium.isEnabled(_:)` |
| 2 | `NSSolariumEnabledIgnoringCompatibility` | `Solarium.EnablementLevel`, `Solarium.enablement(_:)` |
| 3 | `-[NSButtonCell ...]` making AppKit's SwiftUI button (`NSApplication finishLaunching`) | `ViewGraphHostUpdate.begin()`, `PlatformViewDefinition.for(_:)`, then the Swift runtime aborts: `resilient vtable ... contains out-of-bounds method descriptor` |

Steps 1 and 2 are done.  Step 3 is where TextEdit, System Settings and App Store all stop (2026-12-30, private pearOS
VM, no Apple SwiftUICore mapped): an AppKit class has a superclass in SwiftUICore and overrides its methods, so ours
needs that class with the same method table, not only the names.

## What is left

501 names of AppKit and DesignLibrary, 61 of them method descriptors (classes that are subclassed, protocols with
requirements):

| group | names | method descriptors |
|---|---|---|
| `Material`, `_Glass`, their providers and definitions (Liquid Glass) | about 190 | 17 |
| `CoreViewRepresentable`, `CoreViewRepresentableHost` (AppKit views inside SwiftUI) | 47 | 25 |
| `ViewGraphHost`, its delegates, `ViewGraphRootValueUpdater` | about 70 | 13 |
| `EnvironmentValues` keys | 29 | 0 |
| colours, shapes, keyframes, the rest | about 160 | 6 |

Next: the classes and protocols of step 3 (`CoreViewRepresentableHost`, `ViewGraphHost`,
`ViewGraphRootValueUpdater`), declared as Apple declares them (member order gives the method table).  The dyld
repository stays as it is: the default must not change before the desktop works with ours.

## Solarium (implemented)

Observed in SwiftUICore of macOS 26.7.2 (Zword, reflection metadata):

* `EnablementIdiom`: `iOS`, `macOS`, `tvOS`, `watchOS`.  `EnablementLevel`: `disabled`, `compatibility`, `enabled`.
* `isEnabled(_:)` is `enablement(_:) == .enabled`.
* `enablement(_:)`: `disabled` when the feature flag `SwiftUI/Solarium` is off (`SolariumTV` too for tvOS);
  `compatibility` for a program linked before macOS 26; else `enabled`.  A hardware check can also turn it off
  (`com.apple.SwiftUI.IgnoreSolariumHardwareCheck`, `FailSolariumHardwareCheck`).

Ours: `com.apple.SwiftUI.DisableSolarium` stands for the feature flag; `UIDesignRequiresCompatibility` in Info.plist
gives `compatibility` (Apple's documented key; the exact test in Apple's code was not traced); no hardware check.
