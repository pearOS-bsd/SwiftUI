# SwiftUI

Goal: macOS SwiftUI applications run on pearOS BSD unmodified, with the real look and behaviour.

**Layer 3 (UI).** This repository holds no copy of Apple's SwiftUI (the sources under `upstream/` are an independent open implementation, see Credits). SwiftUI, SwiftUICore and RenderBox are Apple's closed frameworks and come from the owner's Mac through `macdeps` (dyld shared cache). Here we keep what is ours: the probe applications, the tests, the evidence of what the real frameworks need from the system, and the tracking of every gap (`docs/GAPS.md`).

## Why SwiftUI does not run today
Evidence in `docs/EVIDENCE.md`. In short:
1. SwiftUI links the **real AppKit** (`NSHostingView`, `NSApplication`). Our `/open/AppKit` replaces AppKit for AppKit-only apps; a SwiftUI app then has two AppKits in one process (bringup-log 2026-11-15).
2. SwiftUICore draws through **RenderBox**, which has no software path: `RBDevice` wraps an `MTLDevice`, `RBShader` compiles Metal shaders, textures and events are `MTLTexture` / `MTLEvent`. No Metal, no pixels.
3. SwiftUI also needs the real QuartzCore render path, CoreImage, IOSurface, Symbols, Combine, the Swift runtime and overlays.

## Plan (each step is a test that must pass before the next)
1. Probe: a minimal SwiftUI app (`Text`, `Button`, `List`), built on the Mac, run on pearOS through the real dyld and cache. Record where it stops (`docs/GAPS.md`).
2. Metal: the `Metal` repository (Metal API over Vulkan). Milestone: `MTLCreateSystemDefaultDevice()` returns a device inside the real RenderBox.
3. Real AppKit from the cache for SwiftUI processes (as the real Dock and Control Center already use), on our SkyLight / WindowServer, with our QuartzCore where the real one needs the GPU.
4. Window with a `Text`; then input, controls, lists, sheets, menus, Settings scene, Charts, Swift Concurrency.
5. Real Apple apps as the compatibility suite: Calculator, Font Book, Preview, Notes, System Settings.

## Our open SwiftUI (`upstream/`, 2026-12-25)
`upstream/SwiftUI` is a source snapshot of an open reimplementation of SwiftUI (modules `SwiftUI` and `SwiftUICore`, ABI module name `SwiftUI` as Apple's), with the packages it builds on. Origin, licences and every change: `upstream/PROVENANCE.md`. It is not yet the SwiftUI that runs on pearOS (that is still Apple's, from the owner's Mac).

State (2026-12-25): 54 % of Apple's declared API and exported names; builds on the macOS VM and on Linux, but does not run yet with its own AttributeGraph backend. Build on macOS (no Apple private frameworks needed):

    cd upstream/SwiftUI && swift build --product SwiftUI

### Building on another Mac (Apple silicon cross-build)

`tools/remote-build.sh` copies the working tree to a Mac over ssh, builds the x86_64 `SwiftUI.framework` there with
`tools/package-framework.sh` and fetches `swiftui-x86_64.tar.gz`.  Nothing is installed on that Mac: it needs ssh with a
key and the Command Line Tools with the macOS 26 SDK, and everything written stays in `~/pearos-build` (about 1.5 GB per
tree name and 0.3 GB of shared cache; it stops when less than 8 GB are free).  Builds wait for each other.

    REMOTE_HOST=<host> REMOTE_USER=<user> sh tools/remote-build.sh /path/to/out

Measured 2026-12-31, clean release builds with 4 jobs: Apple M1 with 8 GB (macOS 27.0, Swift 6.4) 437 s; the x86_64
macOS 26.7 virtual machine with 4 cores (Swift 6.3.3, also loaded by other work) 998 s.  A second run on the M1 with
nothing changed took 102 s.

The archive built on the M1 passes `tests/{system,names,symbols,rest,table,keyframes,toolbar,imagerenderer,settings}`
on the x86_64 virtual machine, and a program built with Apple's SDK opens its window on it.

Both builds use SDK 26.5 and the same flags.  They have the same 48851 exported names except 7 on each side, all
compiler-made symbols of internal types (specializations, witness thunks, metadata caches), and link the same libraries.
Swift 6.4 needs two things that `tools/remote-build-host.sh` sets: `--build-system native` (its default is now Swift
Build, whose output layout `pack-framework.sh` does not read; SwiftPM calls `native` deprecated) and
`-runtime-compatibility-version none` (the back-deployment libraries of the Command Line Tools 27 have no x86_64 slice).
The tests still run on an x86_64 Mac: unpack the archive there and give the folder to `tests/*/run.sh`.  CI and the
published release are still built by `.github/workflows/package.yml`.

How OpenRenderBox draws, and how close it is to Apple: [docs/RENDERBOX.md](docs/RENDERBOX.md).

`tests/probe` is one small program built against Apple's SwiftUI and against ours; `tools/probe-diff.py` compares layout, image size and pixels. `tools/interface-coverage.py` measures the declared API against Apple's `.swiftinterface`, `tools/stub-count.py` the stubs, `tools/swiftui-app-symbols.py` the
symbols the Mac's applications import and we do not define. CI: `.github/workflows/swiftui.yml`.

### ScrollView, List, Form (pearOS code)

`upstream/SwiftUI` has its own `ScrollView`, `List` (with `Section`, selection, `listStyle`) and `Form` (columns and
grouped styles).  `tests/probe-lists` lays 32 scenes out with Apple's SwiftUI and with ours and compares the frames:
31 are identical on macOS 26.7.2 x86_64 (Compute backend, legacy scrollers).  The one difference is `list-long`: Apple's
list creates only the visible rows, ours creates all of them.

How they differ from Apple's:

* Apple backs them with `NSScrollView` and `NSTableView`; ours stay in the view graph and move the content by an offset.
* No row reuse, no momentum bounce, no pinned header shadow, no keyboard selection, no swipe actions, no row move or
  delete, no collapse control on sidebar sections, no `OutlineGroup` initialisers, no `Binding` collection initialisers.
* `ScrollViewReader` and `ScrollViewProxy.scrollTo(_:anchor:)` work as measured on Apple's (the `reader-` scenes of
  `tests/probe-lists`): no movement for an unknown identifier, the least movement without an anchor, and only one scroll
  view moves (the first that holds the view, the innermost of nested ones).  18 scenes give Apple's frames (in the `List` one, ours also creates the
  rows Apple does not).  Animated scrolling, nested scroll views three deep and scroll views that overlap are not
  measured.
* Scroll wheel, scroller drawing, clicks and selection have not been tested by input; only layout and static drawing.

`reef-src` (`SwiftUI.framework/Sources`) was checked first: its ScrollView, List and Form files declare the API with
every body a `_skeleton()` trap, so nothing was taken from it.

    swift build --package-path tests/probe-lists/ours      # SWIFTUI_OPENATTRIBUTESHIMS_COMPUTE=1
    swiftc -swift-version 5 -O tests/probe-lists/Sources/*.swift -o probe-apple
    python3 tools/probe-diff.py apple.txt ours.txt
### Symbols the Mac's applications import (2026-12-29)

`tools/swiftui-app-symbols.py` (run on a Mac) reads the `SwiftUI` / `SwiftUICore` imports of every application in
`/System/Applications` and `/Applications` and ranks the names our objects do not define.  On the macOS 26.7.2 x86_64
VM: 31 applications, 3598 distinct names; defined 2468 (68.6 %) before this work, 2498 (69.4 %) after.

Added: `ScrollViewReader`, `ScrollViewProxy`, `LazyVStack`, `LazyHStack` (same frames as Apple's; they are not lazy and
`pinnedViews` does not pin), `onHover` / `_HoverRegionModifier`, `_TagTraitWritingModifier`, `_TaskModifier2`,
`_TaskValueModifier2`.  The last four only build and export their names: their behaviour has not been run or compared.

Open: extensions that our `SwiftUI` module makes on types of the core module mangle as extensions
(`Image.init(nsImage:)` is `...5ImageVAAE...`, Apple's has no `AAE`); 41 imported names differ only in that
(`EnvironmentValues`, `Color`, `Image`, `Transaction`).  `@_originallyDefinedIn(module: "SwiftUI", ...)` on those types
fixes these names but makes the extensions inside our core module mangle as extensions instead (net 115 names lost),
so it is not used.

### Containers (2026-12-28)
`Grid`, `GridRow`, the `gridCell*` modifiers, `LazyVGrid`, `LazyHGrid` (`Layout/Grid`): the layout code uses only public
API, so `tests/grid/build.sh` compiles it against Apple's SwiftUI and compares frames: 45 of 46 cases identical on
macOS 26.7.2. Known difference: a flexible cell spanning columns that also hold a flexible single cell (`span-flex-300`)
splits the width differently. Not done: the lazy grids create every item (not lazy), pinned headers do not stick, section
headers and footers are untested.

`NavigationStack`, `NavigationLink`, `navigationDestination(for:)`, `navigationTitle` (SwiftUI views), and
`NavigationSplitView`, `TabView` + `tabItem`, `Table` + `TableColumn` (on NSSplitView, NSTabView, NSTableView).
`tests/containers/build.sh` runs copies of them on Apple's SwiftUI next to Apple's own (macOS 26.7.2). The same
cases on our SwiftUI with Compute (target `Containers` of `tests/probe/ours`, on the Mac VM) give the same frames as the
copies (the pushed view of a NavigationStack 1 pt lower):

| case | result |
|---|---|
| Table, two columns | cell frames identical |
| NavigationSplitView, 2 and 3 columns, column width, detail only | content frames identical |
| NavigationStack with a path | destination shown; 36 pt lower than Apple's (back button in the content; Apple: toolbar) |
| TabView | differs: macOS 26 puts the tabs in the window toolbar, ours is an NSTabView with its own tabs |

The probe's `grid` and `lazy-grids` scenes run on our SwiftUI: view sizes and every cell frame equal Apple's (no
pixels yet, that needs RenderBox).

NavigationLink clicks, `.tag` selection changes and `navigationTitle` are not tested. Main gaps (listed at the top of each
file): no `Tab`/`TabContentBuilder`; `Table` has no sorting, row builder or customization and its column protocols are
not ABI compatible. Found on the way: SwiftUI never calls the `body` of a `ViewModifier` that returns its content
unchanged, so such a modifier cannot be used for a side effect.

## Rules
Apple's files are never committed. Everything we write is BSD-2-Clause. Observed Apple behaviour is recorded with its evidence (`docs/EVIDENCE.md`).

## Roadmap as of 2026-11-21 (what a real SwiftUI/AppKit app needs on pearOS to show a window)
A real AppKit program (also a SwiftUI one) draws through four things that are not the same as the path of our own AppKit (`open`):
1. **The window server's SkyLight protocol** (windows, spaces, transactions, events): mostly there (`SkyLight/server`, `WindowServer`); the transaction decoder needs `WSD_OPSET=26` for the 26.7.2 cache.
2. **The CoreAnimation render server** (`com.apple.CARenderServer`): the real QuartzCore of the app sends its layer tree as command streams (ids 40202, 9c42 ...) to this service, which on a Mac is part of the window server. Today `d/darwin/carender-stub` only answers the registration (the Dock then stops in an assertion of QuartzCore, `commit_transaction (scheduled)`). **This is the largest missing piece for any real AppKit app**, and the reason why windows stay at 1x1 and unordered: the commit waits for the render server. Needed: a render server in `d` that parses the streams (`tools/ca/caparse.py` knows the format), keeps the layer tree and hands it to WindowServer's compositor.
3. **Metal** (`Metal/`): RenderBox renders the layers into IOSurface-backed textures: command buffers, render / compute encoders, pipelines, the AIR translator, a Vulkan helper. Device, queue, buffers and textures exist.
4. **Services around the app** (LaunchServices, cfprefsd, appleeventsd, HID, fonts ...): stand-ins in `d/darwin`, `IOKit/hid-stub`.

## Credits
* `upstream/SwiftUI` is derived from **OpenSwiftUI** (https://github.com/OpenSwiftUIProject/OpenSwiftUI), MIT licence, Copyright (c) Kyle-Ye and contributors.
* `upstream/OpenAttributeGraph`, `OpenRenderBox`, `OpenCoreGraphics`, `OpenObservation`: MIT, the same project's authors. `upstream/OpenCombine`: MIT, Sergej Jaskiewicz and contributors. `upstream/Compute`: MIT, James Moschou.
* Parts inside them keep their own notices: Respring (MIT, ktiays), GTK shim (MIT, stackotter), headers from Apple open source (APSL-2.0), Swift runtime headers (Apache-2.0 with Runtime Library Exception).
