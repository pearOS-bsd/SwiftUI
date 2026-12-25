# Evaluation of the open SwiftUI reimplementation and the differential probe (2026-12-15)

Historical record of the evaluation that led to importing the sources into `upstream/SwiftUI` (2026-12-25, origin in
`upstream/PROVENANCE.md`).  Measured then, at version 0.27.0, before the import and the rename.

## Probe (`tests/probe`, CI run 49492662241, macos-26, arm64)

One program (no text: fonts differ) built against Apple's SwiftUI and against the open implementation; both render
headless with `ImageRenderer` and dump a layout trace (written against the public `Layout` protocol), the image size and
every pixel; `tools/probe-diff.py` compares them.  Scenes: `layout`, `state-before`, `state-after`, `geometry`, `gradients`.

| configuration | scenes identical to Apple's | note |
|---|---|---|
| AttributeGraph (Apple's) + RenderBox (Apple's) | 5 of 5 | layout trace, image size, no pixel differs by more than 2/255 |
| Compute + RenderBox (Apple's) | 5 of 5 | Compute loaded next to Apple's AttributeGraph |
| Compute + OpenRenderBox (no Apple RenderBox) | 0 of 5 | `ImageRenderer.cgImage` returns nil |

Limits: the pixels were drawn by Apple's RenderBox in both worlds, so identical pixels prove equal display lists, not
that the open implementation draws; Apple's SwiftUI was loaded in the process too (linked by support libraries); no text,
controls or events.

## Symbol names (CI run 49498029656)

The probe imported 114 SwiftUI symbols and the build exported 76 of them; of the 65,522 names exported by the system
SwiftUI + SwiftUICore it exported 24,342 (37 %), after normalising its former module name (a lower bound: Swift mangling
substitutions hide some matches).  The import of 2026-12-25 gives the modules Apple's ABI name, so no normalisation is
needed any more.  Current numbers: `research/docs/` coverage report.

## Also compared then: `reef-src` SwiftUI.framework

46,935 lines of our own Swift written from the published binary, its own `Element` tree (no AttributeGraph), aimed at
binary compatibility; its coverage was not measured.
