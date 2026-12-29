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

Methods of RenderBox the first five probe scenes reach (lldb, breakpoints on `RB*`): `RBDrawingState` `Init`, `Destroy`,
`DrawShape`, `ConcatCTM`, `TranslateCTM`, `SetIdentifier`; `RBDisplayList` `init`, `concat:`, `setContentRect:`,
`setDefaultColorSpace:`, `setProfile:`, `moveContents`; `RBShape` `setRect:`, `setRoundedRect:cornerSize:cornerStyle:`,
`setEllipseInRect:`, `setRBPath:transform:`, `setRenderingMode:`, `setEOFill:`; `RBFill` `setColor:`,
`setAxialGradientStartPoint:endPoint:stopCount:colors:locations:flags:`.

## Coverage (antialiasing)

Evidence: `lldb` on Apple's probe on the Mac VM (the primitives handed to `render_primitive`, the `PrimitiveGlobals`
and flattener values) and a reading of the disassembled shaders of RenderBox's `default.metallib` (kept outside the
repository).

* Rect, circle and rounded rect (circular or continuous) are not paths: the shader takes a signed distance `d` to the
  shape and draws `smoothstep` of `(h - d) / 2h` with `h = fwidth(d) / 2`, in half precision.  The primitive type and
  its constants are chosen as `RB::Coverage::Primitive::set_globals` chooses them (integral rect: hard edge; very small
  rect: area; continuous corner: the radius is divided by 0.78431374 and becomes a capsule when it does not fit).
* A stroke is `RB::Coverage::Stroke<StrokeablePath>`: the centre line is flattened and the shader takes the distance
  to the segments, `h` being half a pixel.  `RB::Stroke::Flattener` cuts a cubic into `n = ceil(sqrt(3 * L))` segments
  uniform in the curve parameter, `L` being the larger second difference of the control points.  The chords lie inside
  the curve, so the count is visible in the pixels.
* SwiftUI's `Path.stroke` arrives as a path with one stroked element; RenderBox strokes its line, it does not fill the
  outline.  Ours does the same.  Distance coverage is used when the line has no corner (or round joins and caps) and the
  transform scales uniformly.

## Gradients

SwiftUI passes `ORBGradientFlags` 0xc0 (`PerceptualColor`) for a plain `LinearGradient`: Oklab (Bjorn Ottosson).

* Metal: stops are turned into the cube roots of LMS and premultiplied on the CPU; the shader interpolates in half
  precision, cubes, applies the half matrix and encodes through a 4096 entry table of half values
  (`RB::Shader::Tables`), indexed by `bits >> 3`.
* CoreGraphics: `RB::Fill::Gradient::fill` builds a `CGGradient` with 33 stops for two colours, in extended-range sRGB,
  and calls `CGContextDrawLinearGradient`.

## Colours and the CoreGraphics path

* `RBColorFromLinear` encodes sRGB with the exponent 0.41667, not 1/2.4 (0.2 comes out as 0.199997067).
* With no device RenderBox draws through `Coverage::Primitive::fill`: `CGContextFillRect`, `AddEllipseInRect` or
  `AddPath` then `DrawPath`; a stroke is `CGContextStrokePath` of the centre line; colours are in extended-range sRGB.

## Where ours differs

* Shaders are our own, compiled from source at run time.
* Paths that are not one of the primitives, elliptical corners, unequal radii and stroked outlines with corners are
  covered by the exact area of the flattened path in each pixel.  That is not RenderBox's method for general paths,
  which was not examined.
* No gradient dither.  RenderBox's Metal gradients add `(noise * 2 - 1) / 255` from a 32x32 noise texture whose values
  are a data table inside Apple's binary (`noise_data`); it is Apple's data and is not copied.  It accounts for 280 of
  the 316 pixels that differ by 1 in the Metal `gradients` scene (the linear gradient's ten rows).  The other 36 are on
  the edge of the stroked rounded rectangle; their cause was not found.
* One command buffer per image; layers and mask clips are extra render passes.

## Not implemented

Each prints `OpenRenderBox: not implemented: ...` once, and its drawing is missing: filters, shadows and styles; image,
mesh, shader, conic and angular fills; `beginCGContext` (so no text); backdrop layers; repeated, mirrored and
timing-curve gradients; blend modes (Metal renderer: all but normal; CoreGraphics renderer: those outside `CGBlendMode`);
distance rendering modes.  Metal renderer only: inverse or translucent mask clips, two-centre radial gradients, more than
one mask clip or eight clip paths per draw.  The Swift (non-Darwin) classes of OpenRenderBox draw nothing.

## Not verified

arm64; any run on pearOS / FreeBSD (needs `newLibraryWithSource:` of our Metal to compile these shaders, and our
CoreGraphics for the CoreGraphics path); layers, clips, radial gradients, rotated or skewed primitives, dashed and
mitred strokes, unequal corner radii (no probe scene reaches them).

### Release builds and Apple's SwiftUICore

`AppKit.swiftinterface` does `import SwiftUICore`.  Our core has the same ABI name (`-module-abi-name SwiftUI`), so a
program that loads Apple's module next to ours sees two SIL functions per mangled name, and the compiler may take
Apple's body for our declaration.  It then aborts with `DESERIALIZATION FAILURE ... SILFunction type mismatch`: in a
debug build in the mandatory SIL linker, in a release build in `PerformanceSILLinker` (seen for `AnyView.init` in the
`Containers` target).  `upstream/SwiftUI` already compiles its own targets with
`-module-alias SwiftUICore=SwiftUIKernel`, so AppKit's import resolves to our core.  Every program built from source
against our SwiftUI needs the same flag (`tests/*/ours/Package.swift`).  It replaces the former
`-sil-disable-pass=mandatory-linker`, which did not cover the release pipeline.  With the alias, inlinable calls such
as `ProposedViewSize(CGSize)` and string interpolation in `Text` compile too.

The results below are the same in debug and release builds.

## Results (2026-12-28, Mac VM, x86_64, `tests/probe` built with Compute)

Layout trace, view size and image size are Apple's in all seven scenes.  Each path is compared with Apple's same path:
Metal with Metal, CoreGraphics with `RBNullDevice` (the device forced to nil in both programs under `lldb`).  No pixel
differs by more than 1/255; the columns count the pixels that differ by exactly 1.

| scene | pixels | Metal | CoreGraphics |
|---|---|---|---|
| state-before | 504 | 0 | 0 |
| state-after | 1536 | 0 | 0 |
| geometry | 6000 | 0 | 0 |
| layout | 5376 | 0 | 0 |
| gradients | 1824 | 316 | 1 |
| grid | 4602 | 0 | 0 |
| lazy-grids | 6960 | 0 | 0 |

`tools/stub-count.py upstream/OpenRenderBox` (measured before this work on coverage): 76.5 % real (108 empty, 93 trap);
all 93 traps are in the Swift classes used only off Darwin.

## Test

    python3 tools/probe-diff.py apple.txt ours.txt

`apple.txt` and `ours.txt` are the outputs of `tests/probe` built against each (see `.github/workflows/swiftui.yml`).
