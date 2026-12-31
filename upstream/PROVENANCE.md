# Provenance of `upstream/`

Source snapshots taken on 2026-12-25, without upstream git history.

| directory | origin | commit (date) | licence |
|---|---|---|---|
| `SwiftUI/` | https://github.com/OpenSwiftUIProject/OpenSwiftUI | `93700d807dc19a93a418cb37613f770e13d95e1a` (2026-12-25, 0.27.0 + 16) | MIT, Copyright (c) 2023-2025 Kyle-Ye (`SwiftUI/LICENSE`, `SwiftUI/CREDITS.md`) |
| `OpenAttributeGraph/` | https://github.com/OpenSwiftUIProject/OpenAttributeGraph | `c24d9e33b08e1b10c5c1f2e7d169c04fb3d7972d` (2026-12-19) | MIT |
| `OpenAttributeGraph/Checkouts/swift/` | https://github.com/OpenSwiftUIProject/swift-runtime-headers (mirror of swiftlang/swift headers) | `42c0a0f7b02cc040c5a537fc5c577ca9b884dff8` | Apache-2.0 with Runtime Library Exception (`LICENSE.txt` added from swiftlang/swift release/6.3) |
| `Compute/Submodules/swift-runtime-headers/` | https://github.com/jcmosc/swift-runtime-headers (same kind of mirror) | `626688ce65f43a83d5822532e1c9e85f92e21106` | Apache-2.0 with Runtime Library Exception (`LICENSE.txt` added) |
| `OpenRenderBox/` | https://github.com/OpenSwiftUIProject/OpenRenderBox | `ee86b267757a4161322af1d546049916012745ad` (2026-12-20) | MIT |
| `OpenCoreGraphics/` | https://github.com/OpenSwiftUIProject/OpenCoreGraphics | `74786b92ad0a5dc9f677adedaa2cb5cde65b2d1e` (2026-12-13) | MIT |
| `OpenObservation/` | https://github.com/OpenSwiftUIProject/OpenObservation | `b030e44d6471cf1d760137e5da6805cf57aa885b` (2026-10-27) | MIT |
| `OpenCombine/` | https://github.com/OpenSwiftUIProject/OpenCombine (fork of OpenCombine/OpenCombine) | `4348b7071e198e75dd3dfde2d6a6762d0e16504a` (2026-12-21) | MIT, Sergej Jaskiewicz and contributors |
| `Compute/` | https://github.com/OpenSwiftUIProject/Compute (fork of jcmosc/Compute) | `50c75a00869834aa19e82f94ee2b37ca85230f7a` (2026-11-29) | MIT, James Moschou |

Headers from Apple open source inside these trees (APSL-2.0, Apache-2.0) keep their own notices.

`SwiftUI/ObservationSPI/` is ours: an interface of the system's Observation module written from
https://github.com/swiftlang/swift `stdlib/public/Observation` (Apache-2.0 with Runtime Library Exception).  On Darwin
our SwiftUI links the system's Observation, as Apple's does; `OpenObservation` is used only elsewhere.

## Renamed
In file and directory names and file contents, except in `LICENSE` / `NOTICE` files and in every line containing
`Copyright`:

| from | to |
|---|---|
| `OpenSwiftUI` (module, product, type, path names; also `_Core`, `_SPI`, `Macros`, `C...`, tests) | `SwiftUI` |
| `OPENSWIFTUI` (defines, macros, environment variables) | `SWIFTUI` |
| `openSwiftUI`, `openswiftui`, `Openswiftui`, `OpenSWIFTUI` | `swiftUI`, `swiftui`, `Swiftui`, `SWIFTUI` |
| `11OpenSwiftUI` (length-prefixed module name in mangled symbol names in C, Objective-C and Swift) | `7SwiftUI` |
| `org.OpenSwiftUIProject.` (bundle identifiers) | `org.pearos.` |
| `OpenSwiftUIProject` (elsewhere) | `pearOS-bsd` |

The ABI module name of `SwiftUICore` thereby becomes `SwiftUI`, which is Apple's.  The names of the companion packages
(`OpenAttributeGraph`, ...) are unchanged.  Upstream URLs that were renamed in comments do not resolve; use the origins above.

## Not imported
* Upstream CI, developer scripts, agent instruction files, `Package.resolved`, Tuist / Xcode project files, `Example/`,
  `Screenshots/`, `Docs/`, the DocC catalogue, the upstream README.  `Example/` holds interface files derived from
  Apple's frameworks and fonts.
* `Sources/COpenSwiftUI/Shims/CoreServices/Private/LSApplicationWorkspace.h`, `LSOpenConfiguration.h`: class dumps of
  Apple's binaries (header mentions classdump-dyld, GPLv3); their two `#include` lines in `CoreServices_Private.h` are removed.
* `DarwinPrivateFrameworks` (MIT label, but it holds Apple's private frameworks as xcframeworks and interfaces; never taken).
* `Compute/CompatibilityTesting` (Apple's AttributeGraph interface and headers).
* `SymbolLocator` (developer tool, only with `SYMBOL_LOCATOR=1`).

## Data files kept as upstream has them
`SwiftUI/Sources/SwiftUI/Resources/mac-materials.json` (colour and layer numbers of the macOS materials, written by the
upstream project) and `SwiftUI_SPI/Resources/CoreDateProvider.strings` (six date formatting flags).  Both are values
observed on macOS, not Apple files.

## Modified for pearOS
* `SwiftUICore/View/Image/SystemSymbol.swift` (new, BSD-2-Clause) and the call to it in `NamedImage.swift`: SF Symbols
  without linking CoreUI.  `SystemColors.swift`: the Mac's system colours in that build.
* `OpenRenderBox`: image paints (`ORBFill.m` `setORBImage:`, `ORBImage.m` `ORBImageSimpleTransform`, `ORBMetal.m`).
* New files written for pearOS (BSD-2-Clause, not from upstream): `SwiftUI/Sources/SwiftUI/View/Scroll/ScrollView.swift`,
  `ScrollWheel.swift`, `View/List/List.swift`, `ListStyles.swift`, `ContainerRow.swift`, `View/Form/Form.swift`,
  `GroupedFormStyle.swift`.
* `ColumnsFormStyle.swift` implemented, `GroupedFormLabeledContentStyle` (`ListStyle.swift`) and
  `EffectiveFormStyle.isGroupedForm` filled in.
* `SwiftUICore/Layout/Stack/StackLayout.swift`: explicit alignment guides of children are moved by the child's origin.
* `SwiftUI/Sources/SwiftUIBridge`, `SwiftUIExtension` and `Tests/SwiftUIBridgeTests` removed with their targets: they
  extend Apple's SwiftUI from outside, which cannot exist once this module is `SwiftUI`.
* The Swift and clang module of the core is called `SwiftUIKernel` (sources keep `import SwiftUICore` through
  `-module-alias`; product name and ABI module name `SwiftUI` unchanged): Apple's AppKit imports a module named
  `SwiftUICore`, and a module of ours with that name breaks every build that imports AppKit.
* `Compute/Package.swift`: on Apple platforms the ABI module name of `Compute` is `AttributeGraph`, Apple's, because
  AppKit and the SwiftUI cache frameworks import those names.
* `Integration/LegacyPreviewProvider.swift` and `CSwiftUI/Util/PreviewProvider.m` removed, and the Xcode `#Preview`
  initialiser in `PreviewShims.swift`: they adapt these views to Apple's SwiftUI, which cannot exist once this module
  is `SwiftUI`.
* `BorderedButtonStyle_CarMac.swift`, `TextFieldMenuIndicator.swift`: two compile errors with `LINK_COREUI=0` fixed.
* `Package.swift` files: sibling packages are used by path (`USE_LOCAL_DEPS` defaults to 1); `RENDERBOX`, `LINK_*` and
  `SYMBOL_LOCATOR` default to 0, so no Apple private framework is needed or downloaded.
* `SwiftUI/Sources/SwiftUI/View/Control/Button/AppKitButton.swift`: the label of a button gets the content style's colour
  itself instead of the key colour (its replacement while drawing needs RenderBox; the label came out empty).
* `OpenRenderBox`: drawing implemented for pearOS (BSD-2-Clause, behaviour and evidence: `docs/RENDERBOX.md`): new
  `Render/ORBRaster.m` (display list items, drawing state, CoreGraphics renderer; replaces the empty
  `Render/ORBDrawingState.m`), `Render/ORBMetal.m` (Metal renderer), `Render/Private/_ORBRaster.h`, `_ORBMetal.h`;
  `ORBShape.m`, `ORBFill.m`, `ORBDisplayList.m`, `ORBImageRenderer.m`, `Device/ORBDevice.mm` and `Package.swift` changed.
