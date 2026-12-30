// Scenes, windows, control groups, badges and alerts as the program sees them in AppKit.  See run.sh.
import AppKit
import SwiftUI

func say(_ line: String) {
    print(line)
}

func subviews(_ view: NSView) -> [NSView] {
    view.subviews.flatMap { [$0] + subviews($0) }
}

func later(_ seconds: Double, _ work: @escaping () -> Void) {
    DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: work)
}

func window(titled title: String) -> NSWindow? {
    NSApp.windows.first { $0.title == title && $0.isVisible }
}

func size(_ size: CGSize) -> String {
    "\(Int(size.width.rounded()))x\(Int(size.height.rounded()))"
}

func describe(_ title: String) {
    guard let window = window(titled: title) else {
        say("window \(title): none")
        return
    }
    let content = window.contentView?.frame.size ?? .zero
    say("window \(title): content \(size(content)) resizable \(window.styleMask.contains(.resizable))")
}

var openSecond: (() -> Void)?

struct Primary: View {
    @Environment(\.openWindow) private var openWindow
    @Environment(\.withCurrentWindow) private var withCurrentWindow
    @State private var alert = false
    @State private var pressed = "none"

    var body: some View {
        VStack {
            Text("primary")
            ControlGroup {
                Button("One") { say("control group: one") }
                Button("Two") { say("control group: two") }
            }
        }
        .frame(width: 320, height: 200)
        .alert(Text("Title"), isPresented: $alert) {
            Button("OK") {}
        } message: {
            Text("Message")
        } auxiliaryContent: {
            Text("auxiliary").frame(width: 200, height: 30)
        }
        .onAppear {
            openSecond = { openWindow(id: "second") }
            later(1) {
                withCurrentWindow { say("current window: \($0?.title ?? "none")") }
            }
            later(2) { describe("Primary") }
            later(2.5) {
                say("second at launch: \(window(titled: "Second") != nil)")
                say("hidden at launch: \(window(titled: "Hidden") != nil)")
                openWindow(id: "second")
            }
            later(4) {
                describe("Second")
                openWindow(id: "second")
            }
            later(5) {
                say("windows named Second: \(NSApp.windows.filter { $0.title == "Second" && $0.isVisible }.count)")
                openWindow(id: "no-such-scene")
                openWindow(id: "group")
                openWindow(id: "group")
            }
            later(7) {
                say("windows of the group: \(NSApp.windows.filter { $0.title == "Group" && $0.isVisible }.count)")
                window(titled: "Primary")?.makeKeyAndOrderFront(nil)
                alert = true
            }
            later(9) {
                let sheet = window(titled: "Primary")?.attachedSheet
                let buttons = sheet?.contentView.map { subviews($0).compactMap { $0 as? NSButton } } ?? []
                say("alert buttons: \(buttons.map(\.title).filter { !$0.isEmpty })")
                say("alert has an accessory of 200x30: \(sheet?.contentView.map { subviews($0).contains { size($0.frame.size) == "200x30" } } ?? false)")
                NSApp.terminate(nil)
            }
        }
    }
}

@main
struct Program: App {
    init() {
        setvbuf(stdout, nil, _IONBF, 0)
        NSApplication.shared.setActivationPolicy(.regular)
        later(40) { say("timeout"); exit(1) }
    }

    var body: some Scene {
        WindowGroup("Primary") {
            Primary()
        }
        Window("Hidden", id: "hidden") {
            Text("hidden").frame(width: 100, height: 100)
        }
        .defaultVisibility(.hidden)
        Window("Second", id: "second") {
            Text("second").frame(width: 250, height: 150)
        }
        .windowResizability(.contentSize)
        WindowGroup("Group", id: "group") {
            Text("group").frame(minWidth: 210, minHeight: 130)
        }
    }
}
