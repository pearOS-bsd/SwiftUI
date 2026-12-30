// ImageRenderer: what is drawn for text.  Built against Apple's SwiftUI, run on Apple's and, unchanged, on ours.
// Each line: scene, image size, the box of the inked pixels and the sum of their alpha (in whole pixels).
import AppKit
import SwiftUI

@MainActor func describe<V: View>(_ name: String, _ view: V, scale: CGFloat = 2) {
    let renderer = ImageRenderer(content: view)
    renderer.scale = scale
    guard let image = renderer.cgImage else {
        print("\(name): no image")
        return
    }
    let width = image.width, height = image.height
    var data = [UInt8](repeating: 0, count: width * height * 4)
    let context = CGContext(data: &data, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!,
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
    var left = width, right = 0, top = height, bottom = 0
    var alpha = 0, red = 0
    for y in 0..<height {
        for x in 0..<width where data[(y * width + x) * 4 + 3] != 0 {
            left = min(left, x); right = max(right, x + 1)
            top = min(top, y); bottom = max(bottom, y + 1)
            alpha += Int(data[(y * width + x) * 4 + 3])
            red += Int(data[(y * width + x) * 4])
        }
    }
    guard right > 0 else {
        print("\(name): size \(width)x\(height), empty")
        return
    }
    print("\(name): size \(width)x\(height), ink \(left) \(top) \(right - left) \(bottom - top), "
          + "alpha \(alpha / 255), red \(red / 255)")
}

MainActor.assumeIsolated {
    _ = NSApplication.shared
    describe("text", Text("Hello, pearOS"))
    describe("large", Text("Ag").font(.system(size: 40)), scale: 1)
    describe("red", Text("Red text").foregroundStyle(Color(red: 1, green: 0, blue: 0)))
    describe("lines", Text("First line\nSecond").frame(width: 120, height: 50))
    describe("padded", VStack { Text("Title").bold(); Text("detail").font(.caption) }.padding(10))
    describe("on colour", Text("x").padding(4).background(Color(red: 0, green: 0, blue: 1)))
    describe("canvas text", Canvas { context, size in
        context.draw(Text("Canvas"), at: CGPoint(x: size.width / 2, y: size.height / 2))
    }.frame(width: 80, height: 30))
    describe("canvas red text", Canvas { context, size in
        context.draw(Text("Canvas").foregroundStyle(Color(red: 1, green: 0, blue: 0)),
                     at: CGPoint(x: size.width / 2, y: size.height / 2))
    }.frame(width: 80, height: 30))
    describe("canvas shaded", Canvas { context, size in
        var text = context.resolve(Text("Canvas"))
        text.shading = .color(Color(red: 1, green: 0, blue: 0))
        context.draw(text, at: CGPoint(x: size.width / 2, y: size.height / 2))
    }.frame(width: 80, height: 30))
    describe("canvas CoreGraphics", Canvas { context, _ in
        context.withCGContext { cg in
            cg.setFillColor(CGColor(red: 1, green: 0, blue: 0, alpha: 1))
            cg.fill(CGRect(x: 2, y: 3, width: 10, height: 6))
        }
    }.frame(width: 40, height: 20))
}
