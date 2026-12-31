// The items of `.toolbar` in the window's NSToolbar, what a click on one does, and where the labels of a sidebar
// are, as the program sees them in AppKit.  See run.sh.
import AppKit
import SwiftUI

func say(_ line: String) {
    print(line)
    fflush(stdout)
}

@Observable final class Model {
    var count = 0
    var extra = false
    var frames: [String: CGRect] = [:]
}

let model = Model()

struct Frame: ViewModifier {
    var name: String

    func body(content: Content) -> some View {
        content.background(GeometryReader { proxy in
            let frame = proxy.frame(in: .global)
            Color.clear.task(id: frame) { model.frames[name] = frame }
        })
    }
}

struct Primary: View {
    @State private var selection: String? = "All"

    var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                Label("All", systemImage: "square.grid.2x2").modifier(Frame(name: "row")).tag("All")
                Label("Network", systemImage: "network").tag("Network")
            }
        } detail: {
            Text("count \(model.count)")
                .toolbar {
                    ToolbarItem {
                        Button("Add", systemImage: "plus") {
                            model.count += 1
                            say("clicked \(model.count)")
                        }
                    }
                    ToolbarItem {
                        Button("Info", systemImage: "info.circle") { model.extra.toggle() }
                    }
                    if model.extra {
                        ToolbarItem {
                            Button("Extra", systemImage: "star") {}
                        }
                    }
                }
        }
        .frame(width: 600, height: 300)
        .task {
            try? await Task.sleep(for: .seconds(4))
            await drive()
            exit(0)
        }
    }

    /// The items the program's `.toolbar` made: not the spaces, the sidebar button and the separator.
    func items(_ window: NSWindow) -> [NSToolbarItem] {
        (window.toolbar?.items ?? []).filter {
            !$0.itemIdentifier.rawValue.hasPrefix("NSToolbar") && !$0.itemIdentifier.rawValue.contains("sidebar")
                && !$0.itemIdentifier.rawValue.contains("Sidebar") && !$0.itemIdentifier.rawValue.contains("Separator")
        }
    }

    func click(_ item: NSToolbarItem, in window: NSWindow) {
        guard let view = item.view ?? (item.value(forKey: "_itemViewer") as? NSView) else {
            say("no view to click")
            return
        }
        let point = view.convert(NSPoint(x: view.bounds.midX, y: view.bounds.midY), to: nil)
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            let event = NSEvent.mouseEvent(
                with: type, location: point, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
            NSApp.postEvent(event, atStart: false)
        }
    }

    @MainActor
    func drive() async {
        NSApp.activate(ignoringOtherApps: true)
        guard let window = NSApp.windows.first(where: \.isVisible) else { return say("no window") }
        window.makeKeyAndOrderFront(nil)
        try? await Task.sleep(for: .seconds(1))
        say("items \(items(window).count)")
        if let frame = model.frames["row"] {
            // the whole label is inside the window, not cut at its leading edge
            say("sidebar label inside: \(frame.minX >= 0)")
            FileHandle.standardError.write(Data("row \(frame)\n".utf8))
        }
        if let item = items(window).first {
            click(item, in: window)
            try? await Task.sleep(for: .seconds(2))
        }
        say("count \(model.count)")
        model.extra = true
        try? await Task.sleep(for: .seconds(2))
        say("items with extra \(items(window).count)")
        model.extra = false
        try? await Task.sleep(for: .seconds(2))
        say("items again \(items(window).count)")
        await hosted()
    }

    /// The same content in windows the program makes itself: does the toolbar follow there?
    @MainActor
    func hosted() async {
        let content = Text("hosted").toolbar {
            ToolbarItem {
                Button("Add", systemImage: "plus") {}
            }
        }
        func make() -> NSWindow {
            let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 400, height: 200),
                                  styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            return window
        }
        func report(_ name: String, _ window: NSWindow) async {
            window.makeKeyAndOrderFront(nil)
            try? await Task.sleep(for: .seconds(2))
            say("\(name): toolbar \(window.toolbar != nil), items \(items(window).count)")
            window.close()
        }

        let controller = make()
        controller.contentViewController = NSHostingController(rootView: content)
        await report("content view controller", controller)

        let view = make()
        view.contentView = NSHostingView(rootView: content)
        await report("content view", view)

        let split = make()
        let splitController = NSSplitViewController()
        let side = NSHostingController(rootView: List {
            Label("All Connections", systemImage: "square.grid.2x2").modifier(Frame(name: "hosted row"))
        }.listStyle(.sidebar))
        splitController.addSplitViewItem(NSSplitViewItem(sidebarWithViewController: side))
        splitController.addSplitViewItem(NSSplitViewItem(viewController: NSHostingController(rootView: content)))
        split.contentViewController = splitController
        await report("split view controller", split)
        let frame = model.frames["hosted row"] ?? .null
        let left = side.view.convert(frame, to: nil).minX
        say("hosted sidebar label inside: \(left >= 0)")
        FileHandle.standardError.write(Data("row hosted \(frame) in \(side.view.frame) window x \(left)\n".utf8))

        let inside = make()
        let container = NSView(frame: NSRect(x: 0, y: 0, width: 400, height: 200))
        let child = NSHostingView(rootView: content)
        child.frame = container.bounds
        container.addSubview(child)
        inside.contentView = container
        await report("subview", inside)
    }
}

@main
struct Program: App {
    init() {
        NSApplication.shared.setActivationPolicy(.regular)
    }

    var body: some Scene {
        WindowGroup("Toolbar") { Primary() }
    }
}
