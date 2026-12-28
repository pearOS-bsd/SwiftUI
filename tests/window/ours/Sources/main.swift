// Window smoke program: Text, Button and a VStack of rows in an NSHostingView.
// One source for both worlds: Apple's SwiftUI (swiftc) and ours (../ours/Package.swift).
// No interpolation in Text literals: it is inlinable in Apple's SwiftUICore interface and aborts the compiler (see Package.swift).
import AppKit
import SwiftUI

final class Model: ObservableObject {
    @Published var clicks = 0
}

struct Content: View {
    @ObservedObject var model: Model

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("SwiftUI on the Compute graph")
            Button("Click me") {
                model.clicks += 1
                print("clicks \(model.clicks)")
            }
            Text(verbatim: "Clicks: " + String(model.clicks))
            ForEach(0..<3, id: \.self) { i in
                HStack(spacing: 8) {
                    Color(.sRGB, red: Double(i) / 3, green: 0.4, blue: 0.8, opacity: 1).frame(width: 16, height: 16)
                    Text(verbatim: "Row " + String(i + 1))
                }
            }
        }
        .padding(20)
        .frame(width: 320, height: 240, alignment: .topLeading)
    }
}

MainActor.assumeIsolated {
    setvbuf(stdout, nil, _IOLBF, 0)
    let app = NSApplication.shared
    app.setActivationPolicy(.regular)
    let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 320, height: 240),
                          styleMask: [.titled, .closable], backing: .buffered, defer: false)
    window.title = "SwiftUI window"
    window.contentView = NSHostingView(rootView: Content(model: Model()))
    window.center()
    window.makeKeyAndOrderFront(nil)
    app.activate(ignoringOtherApps: true)
    print("window up")
    app.run()
}
