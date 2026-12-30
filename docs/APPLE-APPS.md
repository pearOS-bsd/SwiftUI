# Apple applications with our SwiftUI (2026-12-30)

Which Apple programs run with our SwiftUI as the system's one (dyld, `docs/SYSTEM-SWIFTUI.md` in the dyld repository).

Method: a private pearOS VM (dv26 image, cache disk cache7, today's dyld), our framework built from main `7a9effb`,
the application copied from a Mac to `/tmp/apple` for the test only.  Each action was repeated with Apple's SwiftUI
(`/var/run/pear-swiftui.off`), so a difference is ours and an equal failure is pearOS'.  Not compared with a real Mac.

## Which programs are offered ours

Main executable only, macOS 26: App Store, Contacts, iPhone Mirroring, Mail, Photos, Preview, QuickTime Player miss no
name (Freeform misses 1).  The pearOS applications of the image do not link SwiftUI.

## Results

| program | ours | Apple's SwiftUI | what was done |
|---|---|---|---|
| QuickTime Player | works | the same | silent H.264 movie: play, forward, scrub.  Neither draws the video picture; a movie with AAC audio stays at "Loading..." with both |
| Preview | works | the same | JPEG: open, zoom out, rotate, inspector.  Both: odd image placement, blank view after rotate, empty inspector panel |
| Photos | works as far as the library | the same | "What's New" (equal pixels), Get Started, error 4103 (no photolibraryd) |
| Contacts | dies | dies | Core Data models were missing (macdeps fixed), then no contactsd (the store is XPC) |
| Mail | dies | dies | `LibraryUpgraderException: missing sql script` (a resource not on the cache disk) |
| App Store | **SIGSEGV** | stays up, shows its error page | see below |
| iPhone Mirroring | **dyld: Symbol not found `CommandMenu`** | SIGILL later | its embedded ScreenContinuityUI imports a name ours lacks |

Photos also needs `OpenGL.framework/Resources` to be a link (iso `wsbsd_macdeps`; the dv26 image is older).

## What stops ours from being the system's

**Frameworks that give Apple's SwiftUICore types to SwiftUI.**  App Store dies in `-[JULoadingViewController viewDidLoad]`
(JetUI, in the shared cache).  It makes an `NSHostingController<_ConditionalContent<...>>`, where `_ConditionalContent` is
SwiftUICore's.  The class metadata comes out nil, `objc_allocWithZone` returns nil and our `init(rootView:)` reads it.
The likely cause: ours is the SwiftUI whose `NSHostingController` asks for our `View` protocol, and Apple's SwiftUICore
types conform to Apple's.  dyld's rule looks at the main executable only, so it does not see this.

`NSHostingController.init(rootView:)` is also called by other cache frameworks (Zword, partial scan: PhotosUICore,
ContactsUI, MailUI, FinderKit, NotesUI, SafariServices users and more).  So screens of Photos, Contacts, Mail and Finder
that were not reached here can die the same way.  Possible answers, none done:

1. ours also provides SwiftUICore (needed anyway for "Apple's copy not needed");
2. dyld keeps Apple's SwiftUI when a linked framework uses the hosting classes (safe, but then most Apple programs keep
   Apple's);
3. dyld binds only the main executable to ours and leaves the cache's frameworks on Apple's (two SwiftUI in a process).

**Embedded frameworks** are not examined by dyld either (iPhone Mirroring).
