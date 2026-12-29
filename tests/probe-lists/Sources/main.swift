// Lays the scenes of Scenes.swift out and prints their frames in the format of tools/probe-diff.py.
// usage: Probe [--host | --image] [--only PREFIX] [--png DIR]
//   --host   NSHostingView in a window (needed for Apple's platform-backed views), the default
//   --image  ImageRenderer (headless)
import SwiftUI
import AppKit

let args = CommandLine.arguments
func option(_ n: String) -> String? { args.firstIndex(of: n).map { args[$0 + 1] } }
let useImage = args.contains("--image")

#if USE_OUR_SWIFTUI
print("IMPL ours")
#else
print("IMPL Apple SwiftUI")
#endif

func f(_ v: CGFloat) -> String { String(format: "%.2f", Double(v)) }

@MainActor func turn(_ seconds: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds)) }

@MainActor func run(_ scene: Scene0) {
    frames = [:]
    print("SCENE \(scene.name)")
    fflush(stdout)
    if useImage {
        let renderer = ImageRenderer(content: scene.view)
        renderer.scale = 1
        _ = renderer.cgImage
    } else {
        let host = NSHostingView(rootView: scene.view)
        let window = NSWindow(contentRect: CGRect(origin: CGPoint(x: 100, y: 100), size: scene.size),
                              styleMask: [.borderless], backing: .buffered, defer: false)
        window.appearance = NSAppearance(named: .aqua)
        window.contentView = host
        window.orderFrontRegardless()
        turn(0.6)
        if let dir = option("--png"), let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) {
            host.cacheDisplay(in: host.bounds, to: rep)
            try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: "\(dir)/\(scene.name).png"))
        }
        window.orderOut(nil)
    }
    for (name, r) in frames.sorted(by: { $0.key < $1.key }) {
        print("LAYOUT \(name) \(f(r.minX)),\(f(r.minY)) \(f(r.width))x\(f(r.height))")
    }
    print("SIZE \(Int(scene.size.width)) \(Int(scene.size.height))")
    print("RESULT ok")
    fflush(stdout)
}

MainActor.assumeIsolated {
    NSApplication.shared.setActivationPolicy(.accessory)
    let only = option("--only") ?? ""
    for scene in scrollScenes + listScenes + formScenes + readerScenes + moreScenes where scene.name.hasPrefix(only) {
        run(scene)
    }
}
