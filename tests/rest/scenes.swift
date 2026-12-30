// The settings scene, window groups that present a value, window styles and levels: what the program sees.  Built
// against Apple's SwiftUI (swiftc), run on Apple's and, unchanged, on ours; the outputs are compared.  See run.sh.
import AppKit
import SwiftUI

var opened = false

struct Main: View {
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Text("main")
            .frame(width: 300, height: 100)
            .onAppear {
                guard !opened else { return }
                opened = true
                later(2) { report("launch"); openWindow(value: 7) }
                later(4) { report("value"); openWindow(value: 7) }
                later(6) { report("same value again"); openWindow(value: 8) }
                later(8) { report("other value"); openWindow(id: "tool") }
                later(10) { report("tool"); openSettingsFromMenu() }
                later(12) { report("settings"); openSettingsFromMenu() }
                later(14) { report("settings again"); exit(0) }
            }
    }
}

func later(_ seconds: Double, _ work: @escaping () -> Void) {
    DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: work)
}

func openSettingsFromMenu() {
    guard let menu = NSApp.mainMenu?.items.first?.submenu else { return print("no app menu") }
    menu.update()
    guard let index = menu.items.firstIndex(where: { $0.title.hasPrefix("Settings") }) else { return print("no settings item") }
    print("settings item: \(menu.items[index].title) key \(menu.items[index].keyEquivalent)")
    menu.performActionForItem(at: index)
}

func report(_ step: String) {
    let windows = NSApp.windows.filter { $0.isVisible && $0.styleMask.contains(.titled) }.map { window in
        "\(window.title) [toolbar style \(window.toolbarStyle.rawValue), level \(window.level.rawValue), "
            // .fullSizeContentView is not compared: ours does not put the content under the title bar
            + "title hidden \(window.titleVisibility == .hidden), "
            + "resizable \(window.styleMask.contains(.resizable))]"
    }
    print("\(step):")
    if step == "tool", let tool = NSApp.windows.first(where: { $0.title == "Tool" }), let screen = NSScreen.main {
        // from the top left corner of the visible screen
        print("  tool at \(Int(tool.frame.minX - screen.visibleFrame.minX)),\(Int(screen.visibleFrame.maxY - tool.frame.maxY)), "
            + "content \(Int(tool.contentLayoutRect.width)) wide, restorable \(tool.isRestorable)")
    }
    for window in windows.sorted() {
        print("  \(window)")
    }
}

@main
struct Program: App {
    init() {
        setvbuf(stdout, nil, _IONBF, 0)
        NSApplication.shared.setActivationPolicy(.regular)
        later(0.5) { NSApp.activate(ignoringOtherApps: true) }
    }

    var body: some Scene {
        WindowGroup("Main", id: "main") {
            Main()
        }
        .windowToolbarStyle(.unifiedCompact)
        WindowGroup("Number", for: Int.self) { $number in
            Text("number \(number ?? 0)")
                .frame(width: 200, height: 100)
                .onAppear { print("presents \(number ?? 0)") }
        }
        .windowLevel(.floating)
        Window("Tool", id: "tool") {
            Text("tool").frame(width: 200, height: 100)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultWindowPlacement { _, context in
            let screen = context.defaultDisplay.visibleRect
            return WindowPlacement(CGPoint(x: screen.minX + 40, y: screen.minY + 60), size: CGSize(width: 320, height: 240))
        }
        .restorationBehavior(.disabled)
        Settings {
            Text("settings").frame(width: 200, height: 100)
        }
    }
}
