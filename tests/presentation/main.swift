// View.alert and View.sheet: what the program sees in AppKit.  Built against Apple's SwiftUI (swiftc) and against ours;
// the outputs must be equal.  With the argument "sheet" the alert is left out.  See run.sh.
import AppKit
import SwiftUI

final class Model: ObservableObject {
    @Published var alert = false
    @Published var sheet = false
}

struct Root: View {
    @ObservedObject var model: Model

    var body: some View {
        Text("parent")
            .frame(width: 300, height: 200)
            .alert("Delete the file?", isPresented: $model.alert) {
                Button("Delete", role: .destructive) { print("action: delete") }
                Button("Keep", role: .cancel) { print("action: keep") }
            } message: {
                Text("This cannot be undone.")
            }
            .sheet(isPresented: $model.sheet, onDismiss: { print("sheet dismissed") }) {
                SheetBody()
            }
    }
}

struct SheetBody: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Text("in the sheet")
            .frame(width: 180, height: 90)
            .onAppear {
                print("sheet appeared")
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) { dismiss() }
            }
    }
}

func subviews(_ view: NSView) -> [NSView] {
    view.subviews.flatMap { [$0] + subviews($0) }
}

func later(_ seconds: Double, _ work: @escaping () -> Void) {
    DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: work)
}

setvbuf(stdout, nil, _IONBF, 0)
let app = NSApplication.shared
app.setActivationPolicy(.regular)
let model = Model()
let window = NSWindow(
    contentRect: NSRect(x: 100, y: 100, width: 300, height: 200),
    styleMask: [.titled], backing: .buffered, defer: false
)
window.contentView = NSHostingView(rootView: Root(model: model))
window.makeKeyAndOrderFront(nil)

let withAlert = !CommandLine.arguments.contains("sheet")
later(3) { model.alert = withAlert }
later(6) {
    guard withAlert else { return }
    guard let panel = window.attachedSheet, let content = panel.contentView else {
        print("no alert")
        return
    }
    let views = subviews(content)
    let texts = views.compactMap { ($0 as? NSTextField)?.stringValue }.filter { !$0.isEmpty }
    print("alert texts: \(texts.sorted())")
    let buttons = views.compactMap { $0 as? NSButton }.filter { !$0.title.isEmpty && !$0.isHidden }
    print("alert buttons: \(buttons.map(\.title).sorted())")
    buttons.first { $0.title == "Delete" }?.performClick(nil)
}
later(9) { if withAlert { print("alert open: \(window.attachedSheet != nil), isPresented: \(model.alert)") } }
later(10) { model.sheet = true }
later(16) {
    print("sheet open: \(window.attachedSheet != nil), isPresented: \(model.sheet)")
    exit(0)
}
app.run()
