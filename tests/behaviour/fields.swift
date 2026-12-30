// How the AppKit text field under TextField and SecureField is set up (compare Apple's and ours).
import AppKit
import SwiftUI

struct Root: View {
    @State var text = "Text"
    var body: some View {
        VStack {
            TextField("a", text: $text)
            SecureField("b", text: $text)
            TextField("c", text: $text).textFieldStyle(.roundedBorder)
        }.frame(width: 150)
    }
}

setvbuf(stdout, nil, _IONBF, 0)
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
app.appearance = NSAppearance(named: .aqua)
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 150, height: 100), styleMask: [.borderless], backing: .buffered, defer: false)
window.contentView = NSHostingView(rootView: Root())
window.orderFrontRegardless()

func fields(_ view: NSView) -> [NSTextField] {
    (view as? NSTextField).map { [$0] } ?? view.subviews.flatMap(fields)
}

DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
    print("first responder \(type(of: window.firstResponder as Any)) canBecomeKey \(window.canBecomeKey)")
    for f in fields(window.contentView!) {
        print("bezeled \(f.isBezeled) bezel \(f.bezelStyle.rawValue) bordered \(f.isBordered) draws \(f.drawsBackground) editable \(f.isEditable) editing \(f.currentEditor() != nil) frame \(f.frame.size) background \(f.backgroundColor?.colorNameComponent ?? "-") controlSize \(f.controlSize.rawValue) layer \(f.wantsLayer)")
    }
    exit(0)
}
app.run()
