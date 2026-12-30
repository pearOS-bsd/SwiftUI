# Apple applications with our SwiftUI (2026-12-30)

Owner's decision 2026-12-30: ours is the only SwiftUI (dyld repository, `docs/SYSTEM-SWIFTUI.md`).  A name ours lacks makes a
program fail at launch; there is no fallback to Apple's.

Method: a private pearOS VM (dv26 image, cache disk cache7), dyld `feat/swiftui-exclusive`, our framework from this tree,
each application copied from a Mac (macOS 26.7.2) to `/tmp/apple` for the test only and started for 25 s, then once more
with Apple's SwiftUI (`/var/run/pear-swiftui.off`), so a difference is ours.  "Stays up" means the process lives; a started
program does not always show a window this way.  Not compared with a real Mac.

## Results

| program | ours | Apple's | first reason with ours |
|---|---|---|---|
| QuickTime Player | stays up | stays up | |
| Preview (needs Hydra.framework from the Mac on the dv26 image) | stays up | stays up | |
| System Settings (the image's) | window | window | needed the `Scene.onChange` fix |
| Calculator | dies | stays up | `CommandMenu` |
| Print Center | dies | stays up | `CommandMenu` |
| Font Book | dies | stays up | `HelpButton(anchor:book:)` |
| Tips | dies | stays up | `ButtonRole.close` |
| Screen Sharing | dies | stays up | `InsetListStyle(alternatesRowBackgrounds:)` |
| System Information | dies | stays up | `View.alert(item:content:)` |
| Magnifier | dies | stays up | no message, not examined |
| Weather | dies | stays up | `UIViewRepresentable` (Catalyst) |
| App Store | SIGSEGV | stays up | JetUI, see below |
| iPhone Mirroring | dies | dies | `CommandMenu` |
| Passwords, Notes, Reminders, Shortcuts, Freeform, VoiceOver Utility | dies | dies | `CommandMenu`, `OutlineGroup`, `BorderedListStyle(alternatesRowBackgrounds:)`, `TableRowContent.TableRowBody`, `_AllowsHitTestingModifier: View`, `AppStorage` of `TableColumnCustomization` |
| Clock, FaceTime, Find My, Games, Journal, Maps, Phone, Podcasts, Voice Memos | dies | dies | Catalyst: `UIViewRepresentable`, `UIHostingController`, `UIHostingConfiguration` |
| Photos, Contacts, Mail | dies | dies | not SwiftUI (library, contactsd, a missing sql resource) |

Only the first missing name of each program is listed; there may be more.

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
