import AppKit
import SwiftUI

setvbuf(stdout, nil, _IONBF, 0)
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
app.appearance = NSAppearance(named: .aqua)

let dir = CommandLine.arguments[1]
let filter = CommandLine.arguments.count > 2 ? CommandLine.arguments[2] : ""

func write(_ image: CGImage, _ name: String) {
    let w = image.width, h = image.height
    var px = [UInt8](repeating: 0, count: w * h * 4)
    px.withUnsafeMutableBytes { b in
        CGContext(data: b.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                  space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            .draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
    }
    try! Data("\(w) \(h)\n".utf8 + px).write(to: URL(fileURLWithPath: "\(dir)/\(name).rgba"))
    try! NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])!
        .write(to: URL(fileURLWithPath: "\(dir)/\(name).png"))
}

func run(_ index: Int) {
    guard index < cases.count else { exit(0) }
    let (name, view) = cases[index]
    guard filter.isEmpty || name == filter else { return run(index + 1) }
    print("CASE \(name)")
    let host = NSHostingView(rootView: view)
    let size = host.fittingSize
    print("\(name) size \(size.width) \(size.height)")
    let frame = NSRect(x: 0, y: 0, width: max(1, min(size.width, 600)), height: max(1, min(size.height, 600)))
    let window = NSWindow(contentRect: frame.offsetBy(dx: 100, dy: 100), styleMask: [.borderless], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.backgroundColor = .white
    window.contentView = host
    window.initialFirstResponder = host
    window.orderFrontRegardless()
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
        host.layoutSubtreeIfNeeded()
        if let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) {
            host.cacheDisplay(in: host.bounds, to: rep)
            if let image = rep.cgImage { write(image, "window-\(name)") }
        }
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        if let image = renderer.cgImage {
            write(image, "renderer-\(name)")
        } else {
            print("\(name) renderer: no image")
        }
        window.orderOut(nil)
        run(index + 1)
    }
}

DispatchQueue.main.async { run(0) }
app.run()
