// NSAlert is drawn by AppKit with Apple's SwiftUICore, which asks SwiftUI.framework (ours) for its glue class.
import AppKit
import SwiftUI
let app = NSApplication.shared
app.setActivationPolicy(.regular)
_ = NSHostingView(rootView: Text("x"))
let a = NSAlert()
a.messageText = "Alert from NSAlert"
a.informativeText = "Informative text"
a.addButton(withTitle: "OK")
a.addButton(withTitle: "Cancel")
DispatchQueue.main.asyncAfter(deadline: .now() + 6) { print("still up, ok"); exit(0) }
app.activate(ignoringOtherApps: true)
print("run", a.runModal())
