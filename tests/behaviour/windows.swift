// Scenes and window actions: WindowGroup, Window, WindowGroup(for:), Settings, openWindow, openSettings,
// dismissWindow.  Same program on Apple's SwiftUI and, unchanged, on ours (run.sh).
import AppKit
import SwiftUI

var actions: [String: () -> Void] = [:]

struct Main: View {
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismissWindow) private var dismissWindow
    @Environment(\.openSettings) private var openSettings
    var body: some View {
        let _ = register()
        Text("main").frame(width: 200, height: 100).onAppear { schedule() }
    }
    func register() {
        actions["aux"] = { openWindow(id: "aux") }
        actions["value7"] = { openWindow(value: 7) }
        actions["value8"] = { openWindow(value: 8) }
        actions["group"] = { openWindow(id: "main") }
        actions["settings"] = { openSettings() }
        actions["close-aux"] = { dismissWindow(id: "aux") }
        actions["close-value"] = { dismissWindow(value: 7) }
    }
}

struct Child: View {
    let name: String
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        let _ = (actions["dismiss-\(name)"] = { dismiss() })
        Text(name).frame(width: 150, height: 80)
    }
}

var scheduled = false

func windows() -> String {
    NSApp.windows.filter { $0.isVisible }.map { w in
        "[\(w.title) \(Int(w.contentLayoutRect.width))x\(Int(w.contentLayoutRect.height)) style \(w.styleMask.rawValue)]"
    }.sorted().joined(separator: " ")
}

func menus() -> String {
    (NSApp.mainMenu?.items ?? []).map { item in
        let title = item.submenu?.title ?? item.title
        let items = (item.submenu?.items ?? []).filter { !$0.isHidden }.map { $0.isSeparatorItem ? "-" : $0.title }
        return "\(title){\(items.joined(separator: ","))}"
    }.joined(separator: " ")
}

func schedule() {
    guard !scheduled else { return }
    scheduled = true
    let steps = ["start", "aux", "aux", "value7", "value7", "value8", "group", "settings", "close-aux", "close-value",
                 "dismiss-value 8", "menus"]
    func run(_ i: Int) {
        guard i < steps.count else { exit(0) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            let step = steps[i]
            if step == "menus" {
                NSApp.mainMenu?.items.forEach { $0.submenu?.update() }
                print("menus: \(menus())")
            } else if step != "start" {
                if let action = actions[step] { action() } else { print("no action \(step)") }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                print("\(step): \(windows())")
                run(i + 1)
            }
        }
    }
    run(0)
}

struct WindowsApp: App {
    var body: some Scene {
        WindowGroup("Main", id: "main") { Main() }
        Window("Aux", id: "aux") { Child(name: "aux") }
        WindowGroup(for: Int.self) { $value in Child(name: "value \(value ?? 0)") }
        Settings { Child(name: "settings") }
    }
}

setvbuf(stdout, nil, _IONBF, 0)
DispatchQueue.main.asyncAfter(deadline: .now() + 60) { print("timeout"); exit(1) }
WindowsApp.main()
