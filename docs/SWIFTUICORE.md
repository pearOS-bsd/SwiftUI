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

| 4 | the same button, one step later | `PlatformSystemDefinition` (for `setDefinition`), `ViewGraphHost.init(rootViewType:viewDefinition:)` |

Steps 1 to 3 are done (2026-12-31, private pearOS VM, no Apple SwiftUICore mapped).  Step 3 was AppKit's subclass of
`PlatformViewDefinition` overriding `setHiddenForReuse(_:of:)`, which ours did not declare: an override needs the
method descriptor (`...Tq`), and a trapped one aborts the Swift runtime.  A resilient class or protocol is matched by
descriptor, so only the names matter, not the order of the members.  TextEdit now stops at step 4.

## ViewGraphHost and the button's environment

Step 4 and what followed it are done: `ViewGraphHost`, `ViewGraphRootValueUpdater`, the platform definitions (colour,
system, glass) and the environment values AppKit sets.  AppKit's button now asks our code for its size.  Rules learnt
on the way:

* A resilient class member that is not `final` exports only its thunk (`Tj`) and descriptor (`Tq`).  Where Apple
  exports the direct symbol, the member is `final`.
* A `@frozen` type of Apple's returns in registers, a resilient one through a pointer.  `ViewGraphRootValues` is frozen.
* A member Apple declares in an extension of `EnvironmentValues` or `Color` is mangled with `(extension in SwiftUI)`;
  `tools/pack-framework.sh` adds the alias.

`ViewGraphHost` is the object that owns a view graph, its renderer and its display link; AppKit's SwiftUI controls are
built on it.  `NSHostingView` of ours still does the same work itself (`ViewRendererHost`).  What Apple declares, from
the exports of macOS 26.7.2 (not all of it is implemented):

* `ViewGraphHost`: `init(rootViewType:viewDefinition:)` and `init(rootViewType:outputs:viewDefinition:)`, `setUp`,
  `tearDown(delegate:)`, `setRootView`, `updateRootView(transaction:)`, `delegate`, `updateDelegate`, `renderDelegate`,
  `idiom`, `environment`, `setEnvironment(_:wrapper:)`, `setProposedSize`, `setContainerSize`, `setContainerShape`,
  `setSafeAreaInsets`, `invalidateTransform`, `updateRemovedState`, the display link and update timer,
  `preferenceValue`, `addPreference`, `convertAnchor`, `rootContentPath`, `observeSizeThatFitsChanges`, `as`; nested
  `Idiom`, `Phase`, `LayoutInvalidator`, `AssetCatalogConfiguration`.
* `ViewGraphHostDelegate`: `updateGraphInputs(_:)`.
* `ViewGraphRootValueUpdater: ViewGraphDelegate`: `updateRootView`, `updateEnvironment`, `updateTransform`,
  `updateSize`, `updateSafeArea`, `updateContainerSize`, `updateFocusStore` and more (`Tq` exports).
* `ViewGraphHostEnvironmentWrapper` (`NSSecureCoding`): `environment`, `phase`.

After it: `CoreViewRepresentable` (15 requirements) and `CoreViewRepresentableHost` (10, associated types `Content`;
`CoreViewRepresentable` has `Host` and `Coordinator`), then `Material` and `_Glass`.

## State 2026-12-31: the five test apps start with ours

Private pearOS VM, ours as `SwiftUICore` (missing names replaced by traps), no Apple `SwiftUI`/`SwiftUICore` loaded:

| app | result |
|---|---|
| TextEdit | traffic lights and toolbar drawn; typing and the font pop-up work; the Bold button lights up but the typed text did not turn bold (not compared with Apple's) |
| Calculator | works: 7 + 8 = 15, the red button closes it |
| System Settings | sidebar, pane and toolbar drawn; a click in the sidebar changes the pane |
| Pear Store | sidebar and page drawn |
| Tips | page and toolbar drawn |

The sidebars of System Settings and Pear Store need a WindowServer that leaves the source of a portal visible when no
glass is near it (WindowServer branch `fix/portal-no-glass`).  The default is not switched: it waits for the glass.

### Layers under AppKit's hosting views

AppKit's `_NSCoreHostingView` has a `supportsMixedHierarchy` ivar and answers `!supportsMixedHierarchy` to
`-_shouldArrangeSublayers` (Zword, macOS 26.7.2, AppKit `0x7ff80722fae0`), so AppKit does not attach the layers of its
subviews.  On the Mac the view has plain sublayers and no subviews.  Ours still renders into views (AppKit's
`SwiftUIPlatformViewDefinition` makes them) and `-swiftui_addRenderedSubview:positioned:relativeTo:` puts their layers
into the host's layer.  Not done: rendering plain layers as Apple does.

Two things the launch needed beyond names:

* AppKit uses the attribute graph itself (`AttributeGraph.Attribute`, `AGGraphCreateOffsetAttribute2`), so it must be the
  graph SwiftUICore runs on.  `Compute` has the ABI module name `AttributeGraph`; `tools/pack-framework.sh` exports the
  `AG*` functions of `tools/attributegraph.exports` and makes an `AttributeGraph.framework` that re-exports them.  That
  framework is installed only together with ours as `SwiftUICore`; it is not in the release archive.
* `CoreViewRepresentable` (`SwiftUICore/Integration`): AppKit brings the host class; ours makes it, updates it, sizes it
  and puts it in the display list.  Not done: a view responder for the host and `appendFeature(to:)`.

## ABI shapes that are not names

A matching name is not enough:

* A type that Apple declares `@frozen` comes back in registers.  Ours built without it writes through `rax` instead and
  the caller dies in a trivial initialiser (`GroupLayer.Options(rawValue:)` did).  Comparing each exported function's
  use of `rax` as the indirect result register with the same function in the dyld cache finds these.
* Apple declares some types in extensions, so every name that mentions them has `AAE`, also where the mention is a
  substitution (`Color` written as `0G0`).  `tools/pack-framework.sh` adds those spellings.
* A missing method descriptor is fatal even if the method is never called: the runtime refuses a conformance that names
  a requirement outside the protocol.

## Glass and distance field layers

A material made of SDF layers (DesignLibrary's glass, `Material.Layer.sdfLayer`) is a platform layer of the display
list (`Shape/ShapeStyle/Material/SDFLayerFactory.swift`).  The tree is the one read from Apple's live layers on 26.7.2
for a toolbar capsule: a `CABackdropLayer` named `@0` with the provider's `glassBackground` filter and `marginWidth`,
under it a `CASDFLayer` `@0` with `CASDFOutputEffect` and a `CASDFElementLayer` of the shape; the key and fill highlight
is a `CASDFLayer` with `CASDFKeyFillHighlightEffect`.  The item takes the shape's rectangle and corner radius and is not
clipped.  Gradient, glassHighlight and glassDisplacement contents make a `CASDFLayer` with `CASDFGradientEffect`,
`CASDFGlassHighlightEffect` or `CASDFGlassDisplacementEffect`, filled by property name (the gradient's interpolations
are not set).  That mapping is not compared with Apple's live layers, none of the five test apps produces these
contents, and the WindowServer draws none of the three effects yet.  Not made: customFill, Apple's `SDFPortalLayer`s.

## TextEdit's toolbar compared with Apple's SwiftUICore (2026-12-31)

* The pop-up chevrons were missing: AppKit's pop-up button draws `Image("chevron.popup" / "chevron.pulldown",
  bundle: DesignLibrary)` (also the window controls, `WindowControls/*`).  `SystemSymbol.swift` looked up only the
  system catalogues, so a named image of a bundle was empty.  It now reads the bundle's catalogue
  (`tests/symbols`: `bundle-popup`, `bundle-pulldown` equal to Apple's on pearOS).
* The second toolbar row (paragraph styles, lists) seen with Apple's SwiftUICore is not SwiftUI's: it is the stock
  ruler accessory of `NSTextView`, which the pearOS TextEdit removes on purpose (`apps/textedit-mac`, macOS 26 TextEdit
  has no such row).  With Apple's SwiftUICore the removal (a `dispatch_async`) runs before a later `-updateRuler` puts
  the accessory back, or AppKit restyles its scrollers afterwards; with ours the order is the other way round.
* The selected segment of an alignment control had no blue plate: AppKit's `LiftPortalView` hosts
  `_ViewModifier_Content<LiftPortalEffect>` in a second `_NSCoreHostingView`.  The body of `content` is a view input,
  and it reaches the second graph through the `PreferenceBridge` of the representable's environment, which saves the
  inputs in `wrapOutputs`.  Apple's `CoreViewRepresentable._makeView` calls it (Zword, SwiftUICore 26.7.2); ours did
  not.  With the call the plate is drawn and follows the click, as with Apple's SwiftUICore (private pearOS VM).
  The same call is still missing for the public `NSViewRepresentable` (`PlatformViewRepresentable`): not measured.

## What is left

* Plain layers under AppKit's hosting views.  Apple's hosting view has plain `CALayer`s, `CGDrawingLayer`s and
  `ColorShapeLayer`s and no subviews.  Ours calls AppKit's view definition (`system == .nsView`) for every item, so each
  layer is wrapped in an `NSView`.  Needed: the view updater using two view systems in one host (layers for drawn
  items, views only for platform views).  `CoreViewRepresentable`'s view responder has no user before that (AppKit's
  hosting views hit-test through their subviews), and `appendFeature(to:)` changes nothing for AppKit, which imports no
  `append` of the feature buffer.
* No name of AppKit or DesignLibrary is missing.  `AttributeScopes.SwiftUIAttributes`' `alignment` and `lineHeight` are
  computed, not stored (the deployment target predates CoreText's types).

The table below is the older measure, taken after step 3.

493 names of AppKit and DesignLibrary (after step 3), 61 of them method descriptors (classes that are subclassed, protocols with
requirements):

| group | names | method descriptors |
|---|---|---|
| `Material`, `_Glass`, their providers and definitions (Liquid Glass) | about 190 | 17 |
| `CoreViewRepresentable`, `CoreViewRepresentableHost` (AppKit views inside SwiftUI) | 47 | 25 |
| `ViewGraphHost`, its delegates, `ViewGraphRootValueUpdater` | about 70 | 13 |
| `EnvironmentValues` keys | 29 | 0 |
| colours, shapes, keyframes, the rest | about 160 | 6 |

The dyld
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
