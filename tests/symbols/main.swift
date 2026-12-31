// SF Symbols: one program compiled against Apple's SwiftUI, run on Apple's and on ours (run.sh).  Per case: the view size,
// the first text baseline next to a Text, and the pixels of ImageRenderer at scale 2 (written to the directory given as argument).
import AppKit
import SwiftUI

let cases: [(String, AnyView)] = [
    ("star", AnyView(Image(systemName: "star"))),
    ("plus", AnyView(Image(systemName: "plus"))),
    ("trash", AnyView(Image(systemName: "trash"))),
    ("folder-fill", AnyView(Image(systemName: "folder.fill"))),
    ("chevron", AnyView(Image(systemName: "chevron.right"))),
    ("share", AnyView(Image(systemName: "square.and.arrow.up"))),
    ("info-26", AnyView(Image(systemName: "info.circle").font(.system(size: 26)))),
    ("gear-bold", AnyView(Image(systemName: "gearshape").font(.system(size: 20, weight: .bold)))),
    ("title", AnyView(Image(systemName: "star").font(.title))),
    ("small", AnyView(Image(systemName: "star").imageScale(.small))),
    ("large", AnyView(Image(systemName: "star").imageScale(.large))),
    ("variant-fill", AnyView(Image(systemName: "star").symbolVariant(.fill))),
    ("red", AnyView(Image(systemName: "heart.fill").font(.system(size: 30)).foregroundStyle(.red))),
    ("resizable", AnyView(Image(systemName: "star").resizable().frame(width: 40, height: 40))),
    ("label", AnyView(Label("Trash", systemImage: "trash"))),
    ("button", AnyView(Button {} label: { Image(systemName: "plus") })),
    // A symbol of another bundle's asset catalogue (the chevrons AppKit's pop-up buttons draw).
    ("bundle-popup", AnyView(Image("chevron.popup", bundle: Bundle(path: "/System/Library/PrivateFrameworks/DesignLibrary.framework")))),
    ("bundle-pulldown", AnyView(Image("chevron.pulldown", bundle: Bundle(path: "/System/Library/PrivateFrameworks/DesignLibrary.framework")))),
    ("unknown", AnyView(Image(systemName: "no.such.symbol"))),
]

MainActor.assumeIsolated {
    let dir = CommandLine.arguments[1]
    for (name, view) in cases {
        var baseline = -1.0
        let row = HStack(alignment: .firstTextBaseline, spacing: 0) {
            view.alignmentGuide(.firstTextBaseline) { d in baseline = Double(d[.firstTextBaseline]); return d[.firstTextBaseline] }
            Text("x")
        }
        _ = NSHostingView(rootView: row).fittingSize
        let size = NSHostingView(rootView: view).fittingSize
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        var line = String(format: "%@ size %.1f %.1f baseline %.2f", name, size.width, size.height, baseline)
        if let image = renderer.cgImage {
            let w = image.width, h = image.height
            var px = [UInt8](repeating: 0, count: w * h * 4)
            px.withUnsafeMutableBytes { b in
                CGContext(data: b.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                          space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
                    .draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
            }
            var lo = (w, h), hi = (-1, -1)
            var sum = [0, 0, 0, 0]
            for y in 0..<h {
                for x in 0..<w {
                    let i = (y * w + x) * 4
                    for c in 0..<4 { sum[c] += Int(px[i + c]) }
                    if px[i + 3] > 8 { lo = (min(lo.0, x), min(lo.1, y)); hi = (max(hi.0, x), max(hi.1, y)) }
                }
            }
            line += " image \(w)x\(h) ink \(lo.0),\(lo.1)-\(hi.0),\(hi.1) sum \(sum.map { $0 / 255 })"
            try! Data("\(w) \(h)\n".utf8 + px).write(to: URL(fileURLWithPath: "\(dir)/\(name).rgba"))
            try! NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(dir)/\(name).png"))
        } else {
            line += " no image"
        }
        print(line)
    }
}
