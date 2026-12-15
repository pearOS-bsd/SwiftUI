# OpenSwiftUI, reef-src and Apple's SwiftUI: evaluation and probe (2026-12-15)

Goal of the owner: our SwiftUI must be able to take the place of Apple's on the Mac VM without anyone noticing (same names,
install paths, exported symbols, behaviour).  This file records what was measured, what was decided and what is open.

## 1. The three candidates

| | OpenSwiftUI | reef-src `SwiftUI.framework` | Apple's SwiftUI (today's path on pearOS) |
|---|---|---|---|
| source | github.com/OpenSwiftUIProject/OpenSwiftUI, MIT, 0.27.0, pushed daily, 2.6k stars | `pearOS-bsd/reef-src` `macho/System/Library/Frameworks/SwiftUI.framework`: 1,351 Swift files, 46,935 lines, ours (BSD-2-Clause, SPDX), written from the published binary | closed; comes from the owner's Mac through `macdeps` |
| module / symbol names | `OpenSwiftUI`, `OpenSwiftUICore` (`$s11OpenSwiftUI...`): **source compatible, not binary compatible** | builds module `SwiftUISupport` + wrapper that re-exports under SwiftUI's mangled names (`build.cfg`: `APPLE_MODULE=SwiftUI`, `REDIRECT=.../SwiftUICore`): aimed at binary compatibility | the original |
| architecture | the real one: AttributeGraph (or Compute, a reimplementation) + RenderBox (or OpenRenderBox) + CoreGraphics | its own `Element` tree (stacks, frames, text elements ...), no AttributeGraph | AttributeGraph + RenderBox + Metal |
| builds | yes, on a macOS runner and on the Mac VM (28 min); Linux has a stdout renderer | `build.sh` with swiftc on a Mac; coverage of a build **not measured** (see `NO-MAC-INVENTORY.md` section 4) | n/a |
| exported names of Apple's 65,526 | 22,355 (34 %), measured 2026-11-20 on the Mac VM | not measured | all |
| draws on pearOS | needs RenderBox: on macOS it uses Apple's RenderBox (Metal) or OpenRenderBox | its own drawing through CoreGraphics (no Metal) | RenderBox -> Metal, the open wall (`GAPS.md`) |

## 2. Probe: the same program against Apple's SwiftUI and against OpenSwiftUI (on a macOS runner)

`tests/openswiftui/Sources` is one program (no text: fonts differ).  Built twice by `.github/workflows/openswiftui.yml`:
`swiftc` against Apple's SwiftUI, and a SwiftPM package (`tests/openswiftui/ours`) against OpenSwiftUI at the pinned commit
(`PROVENANCE.md`), with `-DUSE_OPENSWIFTUI`.  Both render headless with `ImageRenderer` and print a dump (the layout trace written
against the public `Layout` protocol, the image size, every RGBA pixel); `tools/probe-diff.py` compares them.

Scenes: `layout` (custom `Layout`, HStack, frames, padding, RoundedRectangle, Circle), `state-before` / `state-after`
(`ObservableObject` + `ForEach`, model changed, second render), `geometry` (proposed size 100x60, GeometryReader, ZStack alignment,
offset, opacity), `gradients` (linear gradient, stroked rounded rectangle).

Result (CI run 49492662241, macos-26, arm64):

| OpenSwiftUI configuration | scenes identical to Apple's | note |
|---|---|---|
| AttributeGraph (Apple's) + RenderBox (Apple's) | **5 of 5** (layout trace, image size, 0 pixels differ by more than 2/255; worst channel delta 0) | |
| Compute (OpenSwiftUIProject, MIT) + RenderBox (Apple's) | **5 of 5** | the Compute framework is loaded next to Apple's AttributeGraph |
| Compute + OpenRenderBox (no Apple RenderBox) | **0 of 5**: `ImageRenderer.cgImage` returns nil | open: the software path of OpenRenderBox is not usable for `ImageRenderer` on macOS |

What this does and does not prove (stated honestly):
* The layout trace is produced by `RecordingColumn`, a `Layout` that conforms to **OpenSwiftUICore's** `Layout` protocol: Apple's
  engine cannot call it, so OpenSwiftUI's own layout engine really ran (the proposals and placements match Apple's exactly, including the
  proposals `0x0`, `40x80`, `nilxnil` that the engine tries).  Run output prints the module that owns the types (`TYPE` line).
* The pixels are drawn by **Apple's RenderBox** in both worlds (OpenSwiftUI hands its display list to it), so identical pixels prove the display lists match, not that
  OpenSwiftUI draws.  The `IMAGE` lines of the dump show what was loaded: **in the OpenSwiftUI run Apple's SwiftUI and SwiftUICore are loaded too** (linked by
  OpenSwiftUI's support libraries), so this is not yet an implementation that stands alone.
* No text, no controls, no events; the probe is deliberately small.

## 3. Inventory: what a program imports

`tools/swiftui-imports.sh <mach-o>` lists the SwiftUI symbols a built program imports (`nm -u`).  The probe imports **113**
`$s7SwiftUI` symbols.  `tools/swiftui-exports-check.sh` counts how many a built `libOpenSwiftUI.dylib` exports under the normalised module name,
`tools/swiftui-exports-total.sh` counts the whole framework by name.  Both run in the `coverage` job (commit message contains `[coverage]`):
(CI run 49498029656, `libOpenSwiftUI.dylib` built on the runner, arm64):
* The probe imports 114 SwiftUI symbols; the build exports **76 of them (67 %)** by name.  The 38 missing are mostly requirement / witness entries of `Layout`,
  `View`, `Animatable` (`...LP11updateCache...Tq`, `...4ViewP05_makeC04view6inputs...`), `ImageRenderer.cgImage` getter, `LinearGradient.init(gradient:startPoint:endPoint:)`,
  `ModifiedContent` / `TupleView` conformance descriptors.  Part of this is an artefact of the comparison: Swift mangling uses substitutions (`AA` = the module) and
  the module name `OpenSwiftUI` has a different length, so a name that exists can still look absent.  The probe nevertheless used `Layout` and `ImageRenderer` correctly: by-name matching is a lower bound.
* Whole framework: the system SwiftUI + SwiftUICore export 65,522 names; OpenSwiftUI exports **24,342 (37 %)** of them after normalising the module name (34 % was measured on 2026-11-20 on x86_64 with an older commit).

## 4. Decision

1. **OpenSwiftUI is not the replacement.** Its symbols are `OpenSwiftUI`-named, so a program built with `import SwiftUI` cannot bind to it by `DYLD_*`
   or by an install-path override: the mangled names in the program (`$s7SwiftUI...`) do not exist in it.  A drop-in needs the module to be called `SwiftUI`
   with Apple's names, which is what reef-src's wrapper (`build.cfg`) is built for, and is the path that keeps the "nobody notices" goal.
2. **OpenSwiftUI is the oracle and a source of MIT code.** It reproduces Apple's layout engine exactly on the probe, runs on the Mac, and its engine and
   Compute are pure Swift/C++: the algorithms (Layout protocol, stacks, geometry, animation, gestures) can be read and ported file by file into the reef-src
   framework with `upstream/` + `PROVENANCE.md` (MIT headers kept), and used as a second implementation in the same differential test (the probe
   source also builds against the reef-src framework once its module is named `SwiftUI`).
3. **Same test, three implementations.** The workflow is the gate for every future implementation: add a job that builds the probe against it and diff against Apple's.
4. **Apple's SwiftUI stays the runtime on pearOS for now** (the 1..114 evidence passes): the open walls are Metal / RenderBox, not SwiftUI itself.
   A stand-alone path (OpenSwiftUI + Compute + a software OpenRenderBox) is the long-term option that avoids Metal; it fails today (section 2, third row).

## 5. Putting ours in place of Apple's on the Mac VM (step 4): not done, why

* The Mac VM was not usable: `/tmp/macvm.lock` was held by another agent for the whole run and `free -g` showed 5-6 GB available (the rule asks for 10).  The macOS CI runner was used instead (rule: "otherwise use macOS CI").
* Technically, with the OpenSwiftUI build the replacement cannot be made for a program built against Apple's SwiftUI (names, section 4.1).  The override that works is the other direction, which the probe does: the **source** is rebuilt against ours (`import OpenSwiftUI`), and the process then shows which images answered.
* For a reef-src build the test to run on the Mac VM is: `DYLD_FRAMEWORK_PATH=<dir with our SwiftUI.framework>` for a program built against Apple's SwiftUI, plus the `IMAGE` list of the dump to verify that ours loaded, under SIP-off conditions of MACHINE.md.  Not run.

## 6. Fraction really implemented

By symbol name: 24,342 of 65,522 (37 %, lower bound), 76 of the 114 symbols the probe imports (67 %).  By behaviour: 5 probe scenes of OpenSwiftUI match Apple's exactly; reef-src and ours-on-pearOS have **no probe result yet**.
