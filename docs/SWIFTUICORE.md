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
| 2 | `NSSolariumEnabledIgnoringCompatibility` | `Solarium.EnablementLevel`, `Solarium.enablement(for:)` |

## Solarium (implemented)

Observed in SwiftUICore of macOS 26.7.2 (Zword, reflection metadata):

* `EnablementIdiom`: `iOS`, `macOS`, `tvOS`, `watchOS`.  `EnablementLevel`: `disabled`, `compatibility`, `enabled`.
* `isEnabled(_:)` is `enablement(for:) == .enabled`.
* `enablement(for:)`: `disabled` when the feature flag `SwiftUI/Solarium` is off (`SolariumTV` too for tvOS);
  `compatibility` for a program linked before macOS 26; else `enabled`.  A hardware check can also turn it off
  (`com.apple.SwiftUI.IgnoreSolariumHardwareCheck`, `FailSolariumHardwareCheck`).

Ours: `com.apple.SwiftUI.DisableSolarium` stands for the feature flag; `UIDesignRequiresCompatibility` in Info.plist
gives `compatibility` (Apple's documented key; the exact test in Apple's code was not traced); no hardware check.
