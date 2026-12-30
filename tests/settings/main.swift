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

func click(_ window: NSWindow, at point: NSPoint) {
    for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
        let event = NSEvent.mouseEvent(
            with: type, location: point, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1
        )!
        NSApp.postEvent(event, atStart: false)
    }
}

/// The distance of a selected row from the top of the content, found from the row's own view.
var selectedRowFromTop: CGFloat = 0

/// Clicks a row of the sidebar list: of its table if it has one, else from where the second row drew itself.
func clickRow(_ index: Int) {
    guard let list = window(titled: "Sidebar"), let content = list.contentView else { return }
    if let table = subviews(content).compactMap({ $0 as? NSTableView }).first {
        let row = table.rect(ofRow: index)
        click(list, at: table.convert(NSPoint(x: row.midX, y: row.midY), to: nil))
    } else {
        click(list, at: NSPoint(x: 60, y: content.frame.height - selectedRowFromTop - CGFloat(index - 1) * 32))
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
                    .background(GeometryReader { proxy in
                        Color.clear.onAppear {
                            if row == 2 { selectedRowFromTop = proxy.frame(in: .global).midY }
                        }
                    })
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
                describe("Primary")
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
