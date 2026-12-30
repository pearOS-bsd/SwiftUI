# Gaps (fill from probe runs; one line each: symptom, cause, owner repository, status)
| symptom | cause | repository | status |
|---|---|---|---|
| Calculator aborts at start in HIServices `_RegisterApplication` (version check) | no `SystemVersion.plist`, no `kern.osproductversion` / `kern.osversion` | iso (plist), darwinator (sysctls) | worked around by hand, to do |
| Calculator blocks in `NSApplication init` -> `_initializeSafeAperture` -> `NSURL getResourceValue` -> LaunchServices `_LSCopyServerStore` (sync XPC to lsd `com.apple.lsd.mapdb`, unanswered) | no lsd | d (`lsd-objc`, then own lsd + csstore) | passes with `lsd-objc` started in the stack |
| Calculator then blocks in `NSApplication _initializeRegisteredDefaults` -> `CFPrefsPlistSource withUncanonicalizedPaths:` (sync XPC to cfprefsd unanswered) | cfprefsd of the Mac does not answer in this stack (started by hand, services looked up too early?) | d (own cfprefsd, NO-MAC roadmap step 1) | open, next |
| RenderBox / Metal | not reached yet (the app never gets past `NSApplication init`) | Metal | open |
| machrun: `_swift_getSingletonMetadata` unimplemented, Swift class instance sizes 8 short | machrun has no Swift runtime; the cache path is the right one | darwinator / dyld | by design |
| CI image lacks `wsbsd_macdeps` / `wsbsd_macstack` (image of 2026-11-19) | the iso workflow runs of 2026-11-19 failed or were cancelled; no newer image | iso | open |
| Clock is Mac Catalyst: it loads `/System/iOSSupport/System/Library/Frameworks/SwiftUI.framework`, so our macOS SwiftUI is never used for it (3 missing names use UIKit) | no macabi build of ours | SwiftUI | open |
| Symbol rendering modes (hierarchical, palette, multicolour), `.background` symbol variants, symbol effects: monochrome only | the symbol is a template bitmap of the glyph | upstream/SwiftUI `SystemSymbol.swift` | open |
| Tiled, nine-part and IOSurface-less images in OpenRenderBox | only `setORBImage` with a CGImage is written | upstream/OpenRenderBox | open |
| pearOS' window server composites only 32-bit layer contents (a gray+alpha CGImage shows nothing) | SwiftUI converts its symbol bitmaps; Apple's compositor takes them | WindowServer | open |
| Preview (signal 10) and Photos (abort) die on pearOS with Apple's SwiftUI too | not examined | pearOS | open |
| Preview and Photos need `Hydra.framework` (a file, not in the shared cache) | not on the cache disk | macdeps | open |
| `CoreGlyphs.car` of pearOS lacks many names Preview asks for | catalogue coverage | glyphs | open |
| `_AllowsHitTestingModifier`: the witness table Apple exports is not emitted (the type is in our `SwiftUI` target, `ViewModifier` in the core) - the one name Freeform misses | module split | SwiftUI | open |
| `upstream/SwiftUI` has no `List`, `ScrollView`, `NavigationStack` / `NavigationSplitView`, `TabView`, `Table`, `Form`, grids | not written upstream | upstream/SwiftUI | open (research `docs/openswiftui-coverage.md`) |
| `upstream/SwiftUI` without Apple frameworks: OpenAttributeGraph's own backend has no value functions, OpenRenderBox draws nothing in the probe | upstream stubs | Compute / OpenRenderBox | open |
| Calculator reaches Metal: `MTLIOAccelServiceGlobalContext init: IOServiceAddMatchingNotification failed e00002c7`; no window | no IOKit accelerator service, no MTLDevice | Metal (+ IOKit) | open, next |
| `ulock_wait` returned 0 instead of the number of other waiters: lost wakeups, hangs of os_unfair_lock | darwinator | darwinator | FIXED (commit, test) |
| missing system data files: `/usr/share/langid`, `/usr/share/icu`, objc/ffi trampolines, framework Resources (AppKit, SFSymbols CoreGlyphs) | not in the cache | macdeps (list from traced failed opens) | done by hand in the VM |
| SwiftUI applications import 1023 of 3598 names ours lacks (31 applications of macOS 26.7.2, 2026-12-29); none missing: App Store, Mail, QuickTime Player, iPhone Mirroring (names only, not run) | not written; top: EnvironmentValues keys, searchable, UIKit hosting types, confirmationDialog, window scene modifiers | upstream/SwiftUI | open (`tools/swiftui-app-symbols.py`) |
| programs with `@Observable` do not link with ours (`Bindable`, `Environment(Type.self)`, `.environment(object)`) | ours uses OpenObservation also on Darwin; Apple programs use the system `Observation`, whose tracking SPI SwiftUI reads | upstream/SwiftUI, OpenObservation | FIXED on the Mac VM (system Observation, UNMODIFIED.md) |
| `NSAlert` aborts in a program that runs on ours through `DYLD_FRAMEWORK_PATH` (`SwiftUIGlue2` cast) | Apple's SwiftUICore stays loaded next to ours | upstream/SwiftUI, dyld | FIXED on the Mac VM (libPearAppleGlue.dylib, UNMODIFIED.md) |
| `ImageRenderer` drew no `Text` | `beginCGContext` was missing | upstream/OpenRenderBox | FIXED (`tests/imagerenderer`; text sizes can differ by 1 pt) |
| `ImageRenderer` draws a placeholder for buttons (Apple draws them), and for AppKit-backed controls (Apple too) | the button label sits in an AppKit view | upstream/SwiftUI `AppKitButton` | open |
| A `TextField` is first responder when a plain `NSWindow` shows it; with Apple's it is not | Apple's hosting view overrides `_setDefaultKeyViewLoop` | upstream/SwiftUI `NSHostingView` | open |
| `ContentUnavailableView` is smaller than Apple's when it has room (Apple uses a large-title style then) | written from the small-frame look | upstream/SwiftUI | open |
| `Divider`, `lineSpacing` under `ImageRenderer`, radio group picker, columns `Form`: 1-2 pt size differences | rounding and spacing | upstream/SwiftUI | open |
| `EnvironmentValues`: the keys of `tests/behaviour/env.swift` have Apple's values except the scene actions | | upstream/SwiftUI | partly (`openWindow` and its relatives: branch `feat/swiftui-settings`) |
| `isPresented` / `presentationMode.isPresented` are false at the root of a hosting view; with Apple's they are true | only the hosting view case is measured | upstream/SwiftUI `PresentationMode` | open |
