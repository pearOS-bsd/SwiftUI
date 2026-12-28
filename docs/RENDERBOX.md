# OpenRenderBox: how it draws

`upstream/OpenRenderBox` stands in for Apple's RenderBox under our SwiftUI.  It draws the way RenderBox does: on the GPU
for an image, with CoreGraphics only where RenderBox itself uses CoreGraphics.

## What Apple does (RenderBox of macOS 26.7.2, x86_64)

Read with REA (Ghidra) from a local copy of the framework (never committed), and observed with `lldb` on the Mac VM while
`tests/probe` ran against Apple's SwiftUI.

| entry | Apple | ours |
|---|---|---|
| `-[RBDevice renderImageInRect:options:renderer:]` | `render_image` -> `make_image_provider` -> `ImageProvider::render_device`: Metal. Per image: `newTextureWithDescriptor:iosurface:plane:`, one render encoder, `drawIndexedPrimitives:...`, `commit`; shaders with function constants; then `ImageProvider::make_cgimage` (a `CGImage` over a data provider) | `Device/ORBDevice.mm` -> `Render/ORBMetal.m` |
| `-[RBNullDevice renderImageInRect:...]` | `render_image(nil, ...)` -> `ImageProvider::render_bitmap`: `mmap`, `RB::CGContext::create_bitmap`, `RB::DisplayList::render(Contents, RB::CGContext&)`: CoreGraphics on the CPU | `Render/ORBImageRenderer.m` -> `Render/ORBRaster.m` |
| `-[RBDisplayList renderInContext:options:]` | `render_contents`: `RB::CGContext` over the caller's `CGContext` | `Render/ORBRaster.m` |

SwiftUI's `ImageRenderer` takes the device when there is a Metal device and `RBNullDevice` otherwise; ours is the same
(`+[ORBDevice sharedDefaultDevice]` is nil without Metal).

The image of Apple's `ImageRenderer` is RGBA8, premultiplied last, rows packed (`bytesPerRow` 40 for width 10), sRGB:
ours is the same.

Methods of RenderBox the five probe scenes reach (lldb, breakpoints on `RB*`): `RBDrawingState` `Init`, `Destroy`,
`DrawShape`, `ConcatCTM`, `TranslateCTM`, `SetIdentifier`; `RBDisplayList` `init`, `concat:`, `setContentRect:`,
`setDefaultColorSpace:`, `setProfile:`, `moveContents`; `RBShape` `setRect:`, `setRoundedRect:cornerSize:cornerStyle:`,
`setEllipseInRect:`, `setRBPath:transform:`, `setRenderingMode:`, `setEOFill:`; `RBFill` `setColor:`,
`setAxialGradientStartPoint:endPoint:stopCount:colors:locations:flags:`.

## Gradients

SwiftUI passes `ORBGradientFlags` 0xc0 (`PerceptualColor`) to `setAxialGradientStartPoint:...flags:` for a plain
`LinearGradient` (read with lldb on the Mac VM), and Apple's pixels follow Oklab: the stops are interpolated in Oklab
(public definition by Bjorn Ottosson) and converted back per pixel.

## Where ours differs

* Shaders are our own, compiled from source at run time.  Coverage is the exact area of the flattened path in each
  pixel, summed in the fragment shader over all segments.  RenderBox's coverage method is different and was not copied.
* One command buffer per image; layers and mask clips are extra render passes.

## Not implemented

Each prints `OpenRenderBox: not implemented: ...` once, and its drawing is missing: filters, shadows and styles; image,
mesh, shader, conic and angular fills; `beginCGContext` (so no text); backdrop layers; repeated, mirrored and
timing-curve gradients; blend modes (Metal renderer: all but normal; CoreGraphics renderer: those outside `CGBlendMode`);
distance rendering modes.  Metal renderer only: inverse or translucent mask clips, two-centre radial gradients, more than
one mask clip or eight clip paths per draw.  The Swift (non-Darwin) classes of OpenRenderBox draw nothing.

## Not verified

arm64; any run on pearOS / FreeBSD (needs `newLibraryWithSource:` of our Metal to compile these shaders); layers, clips
and radial gradients (no probe scene reaches them).

## Results (2026-12-28, Mac VM, x86_64, `tests/probe` built with Compute)

Layout trace, view size and image size are Apple's in all five scenes.  Pixels differing from Apple's by more than
2/255 (worst channel difference in brackets); before this work no scene produced an image.

| scene | pixels | Metal (device) | CoreGraphics (nil device, forced for the test) |
|---|---|---|---|
| state-before | 504 | 0 (0) | 0 (0) |
| state-after | 1536 | 0 (0) | 0 (0) |
| geometry | 6000 | 0 (1) | 0 (1) |
| layout | 5376 | 84 (20) | 76 (23) |
| gradients | 1824 | 118 (37) | 298 (65) |

The remaining Metal differences are on curved edges (circle, continuous corners, the stroked rounded rectangle:
antialiasing) and one column of small differences at the start of the linear gradient.  The CoreGraphics column is our
CoreGraphics path against Apple's Metal image, not against Apple's `RBNullDevice`.

`tools/stub-count.py upstream/OpenRenderBox`: 67.5 % real before (170 empty, 93 trap), 76.5 % after (108 empty, 93 trap).
All 93 traps are in the Swift classes used only off Darwin.

## Results (2026-12-28, Mac VM, x86_64, `tests/probe` built with Compute)

Layout trace, view size and image size are Apple's in all five scenes.  Pixels differing from Apple's by more than
2/255 (worst channel difference in brackets); before this work no scene produced an image.

| scene | pixels | Metal (device) | CoreGraphics (nil device, forced for the test) |
|---|---|---|---|
| state-before | 504 | 0 (0) | 0 (0) |
| state-after | 1536 | 0 (0) | 0 (0) |
| geometry | 6000 | 0 (1) | 0 (1) |
| layout | 5376 | 84 (20) | 76 (23) |
| gradients | 1824 | 118 (37) | 298 (65) |

The remaining Metal differences are on curved edges (circle, continuous corners, the stroked rounded rectangle:
antialiasing) and one column of small differences at the start of the linear gradient.  The CoreGraphics column is our
CoreGraphics path against Apple's Metal image, not against Apple's `RBNullDevice`.

`tools/stub-count.py upstream/OpenRenderBox`: 67.5 % real before (170 empty, 93 trap), 76.5 % after (108 empty, 93 trap).
All 93 traps are in the Swift classes used only off Darwin.

## Test

    python3 tools/probe-diff.py apple.txt ours.txt

`apple.txt` and `ours.txt` are the outputs of `tests/probe` built against each (see `.github/workflows/swiftui.yml`).
