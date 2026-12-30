// tests/settings/hidden.swift: scenes hidden at launch.  When every scene is hidden, the first one still gets its window
// (not on screen), its content appears, and openWindow shows that same window; with a visible scene, hidden ones get
// none.  Built three times (ONE, TWO, VISIBLE); the output on ours is compared with the output on Apple's (run.sh).
import SwiftUI
import AppKit

func say(_ s: String) { print(s) }
func windows(_ at: String) {
    let w = NSApp.windows.filter { $0.styleMask.contains(.titled) }
    say("\(at): windows \(w.map { "'\($0.title)' visible \($0.isVisible)" })")
}
final class Delegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ n: Notification) {
        windows("didFinishLaunching")
        DispatchQueue.main.asyncAfter(deadline: .now() + 8) { windows("at the end"); exit(0) }
    }
}
struct Root: View {
    var name: String
    var opens: Bool
    @Environment(\.openWindow) var openWindow
    var body: some View {
        Text(name).frame(width: 200, height: 100)
            .onAppear {
                say("\(name) appears")
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                    windows("before openWindow")
                    let first = NSApp.windows.first { $0.styleMask.contains(.titled) }
                    guard opens else { return }
                    openWindow(id: "main")
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                        windows("after openWindow")
                        say("same window: \(NSApp.windows.first { $0.styleMask.contains(.titled) } === first)")
                    }
                }
            }
    }
}
@main
struct Program: App {
    @NSApplicationDelegateAdaptor var delegate: Delegate
    init() { setvbuf(stdout, nil, _IONBF, 0); NSApplication.shared.setActivationPolicy(.regular) }
    var body: some Scene {
        #if VISIBLE
        Window("Visible", id: "visible") { Root(name: "visible", opens: false) }
        #endif
        Window("Main", id: "main") { Root(name: "main", opens: true) }
            .defaultVisibility(.hidden)
        #if TWO
        Window("Other", id: "other") { Root(name: "other", opens: false) }
            .defaultVisibility(.hidden)
        #endif
    }
}
