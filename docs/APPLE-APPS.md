# Apple applications with our SwiftUI (2026-12-30)

Owner's decision 2026-12-30: ours is the only SwiftUI (dyld repository, `docs/SYSTEM-SWIFTUI.md`).  A name ours lacks makes a
program fail at launch; there is no fallback to Apple's.

Method: a private pearOS VM (dv26 image, cache disk cache7), dyld `feat/swiftui-exclusive`, our framework from this tree,
each application copied from a Mac (macOS 26.7.2) to `/tmp/apple` for the test only and started for 25 s, then once more
with Apple's SwiftUI (`/var/run/pear-swiftui.off`), so a difference is ours.  "Stays up" means the process lives; a started
program does not always show a window this way.  Not compared with a real Mac.

## Results (sweep of 2026-12-30, night)

Each program is started on the dv26 image and judged by a screenshot and its windows, not only by the process staying up.
"Apple's" is the same start with Apple's SwiftUI.

| program | with ours | note |
|---|---|---|
| Print Center | window; the add button opens "Add Printer" | needed table sorting by column |
| Font Book | window with the fonts | toolbar buttons missing; a yellow "cannot draw" sign shows behind each tile |
| Screen Sharing | window | toolbar buttons missing (Apple's shows sidebar, view, menu and add); sidebar icons cut |
| System Information | window, the same picture as Apple's | |
| System Settings (the image's) | window; a click changes the pane | |
| QuickTime Player | stays up without a window, as with Apple's | no document opened in this sweep |
| Preview | not run: the dv26 image lacks `Hydra.framework` (a library of Apple's, not SwiftUI) | |
| Photos | dies, as with Apple's | not SwiftUI |
| Calculator | dies; Apple's stays up | a view's body uses `popoverTip` of TipKit, a cache framework (below) |
| Tips | dies; Apple's stays up | a view's body uses a modifier of a cache framework (`onTipActionURL`) |
| Magnifier | dies; Apple's shows its window | `MagnifierSupport`, a cache framework, uses a name ours lacks (`0xBAD4007`) |
| App Store | dies; Apple's stays up | JetUI, a cache framework (below) |
| VoiceOver Utility | all names present; dies with Apple's too (`nil file argument`) | not SwiftUI |
| Passwords | all names present; dies with Apple's too (SIGILL) | not SwiftUI |
| Notes, Reminders | die with Apple's too | not SwiftUI |
| Games | dies (`Body` of `MoltresApp` cannot be demangled); Apple's dies too | cause with ours not examined |
| Freeform | dies: `ScrollPosition(idType:)` | its embedded frameworks lack 54 names |
| iPhone Mirroring | dies: `OffsetShape` | its embedded frameworks lack 60 names (keyframes, window drag, ...) |
| System Settings (Apple's copy) | window (fixed after the sweep, below) | |
| Shortcuts | not started (45 names missing) | table rows (`TableRow`, `Section` of rows) |

`tools/swiftui-app-symbols.py` reads only the programs' main executables; the names of embedded frameworks were counted with
`dyld_info -imports` on each file under `Contents/Frameworks`.

A compiled program that builds its views with a modifier of a cache framework (TipKit's `popoverTip`) fails in the Swift
runtime ("subject type x does not conform to protocol View"): the cache framework asks for Apple's SwiftUICore `View`, the
program's type conforms to ours.  It is the same limit as App Store's and needs ours as the cache's SwiftUICore too.

Screenshots are kept on the test machine only (they show Apple's programs).

## Second pass (2026-12-31)

| program | state with ours |
|---|---|
| Font Book | `.toolbar` items are in the window's toolbar; the yellow sign behind the tiles is still there |
| Screen Sharing | sidebar as a sidebar list, icons whole; its own toolbar buttons still do not show (only the search field) |
| Magnifier | no name missing any more; still dies, demangling `MAGApp.Body` (likely the two SwiftUICores below) |
| Contacts | dies with Apple's SwiftUI too.  The store's data model and the strings were missing (`macdeps` brings them now); next, `+[ABPerson builtInLabels]` gets nil, after Core Data fails to reach its XPC store |
| Mail | dies with Apple's SwiftUI too.  The library's SQL schema was missing (`macdeps` brings it now); next, a `MailUI` colour is nil (`MUIBucket.swift:20`) |
| Games | dies with Apple's SwiftUI too (SIGILL); not examined further |

`tools/cache-symbols.sh` lists what a framework of the shared cache takes from SwiftUI and ours lacks (`dyld_info` shows
nothing for cache images).  Exporting the names is not enough by itself: a cache framework passes views of Apple's
SwiftUICore to our generic types.

## Third pass: the names (2026-12-31)

On the second pass's build, checked again on pearOS: Screen Sharing shows its own toolbar buttons (sidebar, view, menu,
add, search) and Font Book shows no yellow sign behind its tiles.  The table above is older than that build.

`GameStoreKit`, `_JetEngine_SwiftUI`, `AccountsUISettings`, `ContactsUICore`, `ContactsUI`, `CalendarUIKit`,
`MagnifierSupport`, Freeform, iPhone Mirroring, Shortcuts, Font Book, Screen Sharing and Magnifier now miss no SwiftUI
name (checked with `tools/cache-symbols.sh` and `dyld_info -imports` against macOS 26.7.2).  That a name is there does not
say it does what Apple's does.

| names | what they do on ours |
|---|---|
| `KeyframeTimeline`, keyframe tracks | the same values as Apple's (`tests/keyframes`) |
| `keyframeAnimator`, `phaseAnimator`, scroll target behaviours, `ScrollPosition`, table rows, `Tab`/`TabSection`, shapes, `SequenceGesture` | work, not compared with Apple's |
| table headers and row modifiers; tab badges, roles and section headers | not drawn |
| `SequenceGesture` | both gestures see the events from the start |
| `_DelayedPreferenceView`, `_PreferenceReadingView`, `_OverlayPreferenceModifier` | partial: the closure gets the key's default value |
| widgets and controls, presentation sizing, navigation transitions, private materials (drawn as the regular one), symbol effects, several window, toolbar and accessibility modifiers | link only: nothing happens |

## Catalyst

Catalyst programs use the SwiftUI of `/System/iOSSupport`, built on UIKit.  The framework search path gives them ours, which
is the macOS build, so they fail.  Serving them needs a UIKit build of ours, not only more names.

## SwiftUICore of the shared cache

AppKit and DesignLibrary keep Apple's SwiftUICore, and so does every other cache framework.  Ours cannot replace it yet:
AppKit needs 247 names ours lacks (`swiftuicore-gap-AppKit.txt`), DesignLibrary 306 (`swiftuicore-gap-DesignLibrary.txt`),
518 together; with ours in its place every AppKit program dies at `NSSolariumEnabled`.  The names are attributed to the two
frameworks from the cache's patch table (`ipsw dyld patches`) and the GOT slots their code refers to, against the framework
of 2026-12-29.

So App Store still dies: JetUI (in the cache) makes an `NSHostingController` of Apple's `_ConditionalContent`, which does not
conform to our `View`.  Other cache frameworks that host SwiftUI views can fail the same way.

## System Settings copied from a Mac (2026-12-31)

The image's `System Settings` is pearOS' own program.  Apple's, copied to `/tmp/apple`, stayed running with no window at
all on ours.  Its only scene is `Window(id: "main")` with `.defaultVisibility(.hidden)`; a `View.onChange` in that window
calls `openWindow(id: "main")` when the panes are found.  Apple's SwiftUI makes the window at launch without putting it on
screen; ours made none, so the content never ran.  Fixed (`AppKitAppDelegate`), measured on macOS 26.7.2 with
`tests/settings/hidden.swift` and with a probe in Apple's System Settings.  One difference stays: on ours the content
appears before `applicationDidFinishLaunching`, on Apple's just after it.

On pearOS the window is now made as with Apple's SwiftUI, and **is still not on screen with either**: the image has no
`/System/Library/ExtensionKit/Extensions`, so the program never finds its panes and never calls `openWindow`.  Copying the
extensions' bundles there was not enough (Launch Services of pearOS does not serve them as ExtensionKit does).  A window
listed by `wswins` is not proof that it is visible: use `WSWINS_ONSCREEN=1` or a screenshot.

