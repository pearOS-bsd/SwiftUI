// Renders Probe headless with ImageRenderer and prints a dump on stdout: layout trace, image size, RGBA pixels.
#if USE_OPENSWIFTUI
import OpenSwiftUI
#else
import SwiftUI
#endif
import CoreGraphics
import Foundation

#if USE_OPENSWIFTUI
print("IMPL OpenSwiftUI")
#else
print("IMPL Apple SwiftUI")
#endif

MainActor.assumeIsolated {
    let renderer = ImageRenderer(content: Probe())
    renderer.scale = 1
    guard let image = renderer.cgImage else { print("RESULT no-image"); exit(2) }
    for l in layoutLog.sorted() { print("LAYOUT " + l) }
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
