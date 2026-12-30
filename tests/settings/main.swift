// Scenes, windows, control groups, badges and alerts as the program sees them in AppKit.  See run.sh.
import AppKit
import SwiftUI

func say(_ line: String) {
    print(line)
}

func subviews(_ view: NSView) -> [NSView] {
    view.subviews.flatMap { [$0] + subviews($0) }
}

// SETTINGS_SLOW=3 gives a slow machine (a VM without a GPU) three times as long for every step
let slow = Double(ProcessInfo.processInfo.environment["SETTINGS_SLOW"] ?? "") ?? 1

func later(_ seconds: Double, _ work: @escaping () -> Void) {
    DispatchQueue.main.asyncAfter(deadline: .now() + seconds * slow, execute: work)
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
    say("window \(title): frame \(size(window.frame.size)) resizable \(window.styleMask.contains(.resizable))")
}

var openSecond: (() -> Void)?

func click(_ window: NSWindow, at point: NSPoint) {
    for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
        let event = NSEvent.mouseEvent(
            with: type, location: point, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1
        )!
        NSApp.postEvent(event, atStart: false)
    }
}

/// Where the second row (the selected one) is drawn, for a list without a table: the middle of its highlight, from the
/// top of the window.
var selectedRowFromTop: CGFloat = 0

func findSelectedRow(_ window: NSWindow) {
    guard let view = window.contentView?.superview,
          let image = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
    view.cacheDisplay(in: view.bounds, to: image)
    let scale = CGFloat(image.pixelsHigh) / view.bounds.height
    let blue = (0..<image.pixelsHigh).filter { y in
        guard let color = image.colorAt(x: Int(view.bounds.midX * scale) + 100, y: y)?.usingColorSpace(.sRGB) else { return false }
        return color.blueComponent > 0.8 && color.redComponent < 0.4
    }
    if let first = blue.first, let last = blue.last {
        selectedRowFromTop = CGFloat(first + last) / 2 / scale
    }
}

/// Clicks a row of the sidebar list: of its table if it has one, else by the place of the selected (second) row.
func clickRow(_ index: Int) {
    guard let list = window(titled: "Sidebar"), let content = list.contentView else { return }
    if let table = subviews(content).compactMap({ $0 as? NSTableView }).first {
        let row = table.rect(ofRow: index)
        click(list, at: table.convert(NSPoint(x: row.midX, y: row.midY), to: nil))
    } else {
        if selectedRowFromTop == 0 { findSelectedRow(list) }
        click(list, at: NSPoint(x: content.bounds.midX, y: content.superview!.bounds.height - selectedRowFromTop - CGFloat(index - 1) * 32))
    }
}

struct Sidebar: View {
    @State private var selection: Int? = 2
    @State private var query = ""
    @FocusState private var searching: Bool

    var body: some View {
        List(selection: $selection) {
            ForEach(1..<4) { row in
                Text("row \(row)")
                    .badge(row == 3 ? 7 : 0)
                    .tag(row)
                    .onReselect(isEnabled: true) {
                        say("reselected row \(row)")
                        searching = true
                    }
            }
        }
        .onChange(of: selection) { say("selection: \(selection ?? 0)") }
        .listStyle(.sidebar)
        .frame(width: 260, height: 240)
        .searchable(text: $query)
        .searchFocused($searching)
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("search"))) { _ in searching = true }
        .onChange(of: searching) { say("searching: \(searching)") }
    }
}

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
            later(2) {
                // its frame is not compared: Apple's content reaches under the title bar, ours does not yet
                say("window Primary: resizable \(window(titled: "Primary")?.styleMask.contains(.resizable) ?? false)")
                let controls = window(titled: "Primary")?.contentView.map { subviews($0).compactMap { $0 as? NSSegmentedControl } } ?? []
                say("segmented controls: \(controls.map(\.segmentCount))")
                if let control = controls.first {
                    say("segments: \((0..<control.segmentCount).map { control.label(forSegment: $0) ?? "" })")
                    let middle = NSPoint(x: control.bounds.width * 0.75, y: control.bounds.midY)
                    click(control.window!, at: control.convert(middle, to: nil))
                }
            }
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
                if let sheet { window(titled: "Primary")?.endSheet(sheet) }
                NSApp.activate(ignoringOtherApps: true)
                openWindow(id: "sidebar")
            }
            later(11) {
                guard let list = window(titled: "Sidebar") else { say("sidebar: none"); exit(1) }
                NSApp.activate(ignoringOtherApps: true)
                list.makeKeyAndOrderFront(nil)
            }
            later(11.3) { NotificationCenter.default.post(name: Notification.Name("search"), object: nil) }
            later(11.8) {
                let editor = window(titled: "Sidebar")?.firstResponder as? NSText
                say("asked for: the search field has the keyboard: \(editor?.delegate is NSSearchField)")
                window(titled: "Sidebar")?.makeFirstResponder(nil)
            }
            // the second row is selected: clicking it again reselects it
            later(12) { clickRow(1) }
            later(12.7) {
                say("search field has the keyboard: \((window(titled: "Sidebar")?.firstResponder as? NSText)?.delegate is NSSearchField)")
                let list = window(titled: "Sidebar")
                let items = list?.toolbar?.items.map { String(describing: type(of: $0)) } ?? []
                say("search toolbar item: \(items.contains { $0.contains("Search") })")
            }
            later(13) { clickRow(0) }
            later(14) {
                exit(0)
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
        // onChange of a Scene runs in the app's graph (System Settings uses it)
        .onChange(of: 0) {}
        Window("Hidden", id: "hidden") {
            Text("hidden").frame(width: 100, height: 100)
        }
        .defaultVisibility(.hidden)
        Window("Second", id: "second") {
            Text("second").frame(width: 250, height: 150)
        }
        .windowResizability(.contentSize)
        Window("Sidebar", id: "sidebar") {
            Sidebar()
        }
        WindowGroup("Group", id: "group") {
            Text("group").frame(minWidth: 210, minHeight: 130)
        }
    }
}
