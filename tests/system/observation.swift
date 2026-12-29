// A compiled program with @Observable classes (the system Observation module): every change reaches the views.
import AppKit
import SwiftUI
import Observation

@Observable final class Model { var n = 0; var on = false }

struct Child: View {
    @Environment(Model.self) var model
    var body: some View { Text("env \(model.n)") }
}
struct Root: View {
    @State var model = Model()
    var body: some View {
        VStack {
            Text("count \(model.n)")
            Child().environment(model)
            Bind(model: model)
        }.padding().frame(width: 300, height: 200)
        .onAppear {
            for i in 1...3 {
                DispatchQueue.main.asyncAfter(deadline: .now() + Double(i)) { model.n += 1; print("set", model.n); fflush(stdout) }
            }
        }
    }
}
struct Bind: View {
    @Bindable var model: Model
    var body: some View {
        let _ = { print("body n=\(model.n)"); fflush(stdout) }()
        Toggle("toggle \(model.n)", isOn: $model.on)
    }
}
let app = NSApplication.shared
app.setActivationPolicy(.regular)
let w = NSWindow(contentRect: NSRect(x: 100, y: 300, width: 300, height: 200), styleMask: [.titled], backing: .buffered, defer: false)
w.contentView = NSHostingView(rootView: Root())
w.makeKeyAndOrderFront(nil)
app.activate(ignoringOtherApps: true)
DispatchQueue.main.asyncAfter(deadline: .now() + 8) { exit(0) }
app.run()
