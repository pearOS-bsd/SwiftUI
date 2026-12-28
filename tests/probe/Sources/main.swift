// Renders the scenes of Scene.swift headless with ImageRenderer and prints a dump on stdout, per scene:
// the layout trace, the image size and the RGBA pixels (see tools/probe-diff.py).
import SwiftUI
import CoreGraphics
import Foundation
import MachO

#if USE_OUR_SWIFTUI
print("IMPL ours")
#else
print("IMPL Apple SwiftUI")
#endif

// The module that owns the types the program uses: SwiftUICore.* in both builds (see IMAGE below).
print("TYPE " + String(reflecting: Rectangle.self) + " " + String(reflecting: (any Layout).self))

// Which images the process really loaded: proves which implementation answered.
for i in 0..<_dyld_image_count() {
    if let n = _dyld_get_image_name(i) {
        let s = String(cString: n)
        if ["SwiftUI", "AttributeGraph", "RenderBox", "Compute"].contains(where: { s.contains($0) }) { print("IMAGE " + s) }
    }
}

@MainActor func dump(_ name: String, _ renderer: ImageRenderer<some View>) {
    layoutLog = []
    print("SCENE \(name)")
    let rendered = renderer.cgImage
    for l in layoutLog.sorted() { print("LAYOUT " + l) }
    // the view size in points does not need an image (drawing does: without a RenderBox there is none)
    renderer.render { size, _ in print("VIEWSIZE \(sz(size))") }
    guard let image = rendered else { print("RESULT no-image"); return }
    let w = image.width, h = image.height
    print("SIZE \(w) \(h)")
    var px = [UInt8](repeating: 0, count: w * h * 4)
    let cs = CGColorSpace(name: CGColorSpace.sRGB)!
    px.withUnsafeMutableBytes { buf in
        let ctx = CGContext(data: buf.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                            space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
    }
    for y in 0..<h {
        print("ROW " + (0..<w).map { x in (0..<4).map { String(format: "%02x", px[(y * w + x) * 4 + $0]) }.joined() }.joined(separator: " "))
    }
    print("RESULT ok")
}

MainActor.assumeIsolated {
    let r1 = ImageRenderer(content: Probe()); r1.scale = 1
    dump("layout", r1)

    let model = Counter()
    let r2 = ImageRenderer(content: Bars(model: model)); r2.scale = 1
    dump("state-before", r2)
    model.count = 5
    // the renderer re-renders after the observed object published and the main run loop turned
    RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3))
    dump("state-after", r2)

    let r3 = ImageRenderer(content: Geometry()); r3.scale = 1
    r3.proposedSize = ProposedViewSize(width: 100, height: 60)
    dump("geometry", r3)

    let r4 = ImageRenderer(content: Gradients()); r4.scale = 1
    dump("gradients", r4)

    let r5 = ImageRenderer(content: Grids()); r5.scale = 1
    dump("grid", r5)

    let r6 = ImageRenderer(content: LazyGrids()); r6.scale = 1
    r6.proposedSize = ProposedViewSize(width: 120, height: nil)
    dump("lazy-grids", r6)
}
