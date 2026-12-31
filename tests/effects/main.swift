// Effects that need drawing or a pointer: each run is one section, EFFECTS_SECTION names it.  See run.sh.
import AppKit
import SwiftUI
import UniformTypeIdentifiers

// (not an argument: AppKit takes one for a file to open, and then Apple's WindowGroup opens no window)
let words = (ProcessInfo.processInfo.environment["EFFECTS_SECTION"] ?? "text").split(separator: " ").map(String.init)
let section = words[0]
let slow = Double(ProcessInfo.processInfo.environment["EFFECTS_SLOW"] ?? "") ?? 1
let shots = ProcessInfo.processInfo.environment["EFFECTS_SHOTS"] ?? NSTemporaryDirectory()

func say(_ line: String) { print(line) }

func later(_ seconds: Double, _ work: @escaping () -> Void) {
    DispatchQueue.main.asyncAfter(deadline: .now() + seconds * slow, execute: work)
}

/// Runs the steps one after the other, a second apart, then ends.
func steps(_ work: [() -> Void]) {
    var at = 2.0
    for step in work {
        later(at, step)
        at += 1
    }
    later(at + 1) { exit(0) }
}

func subviews(_ view: NSView) -> [NSView] {
    view.subviews.flatMap { [$0] + subviews($0) }
}

/// The height of the title bar: Apple's content view is under it, ours starts below it.
func top(_ window: NSWindow) -> CGFloat { window.frame.height - window.contentLayoutRect.maxY }

var mainWindow: NSWindow { NSApp.windows.first { $0.isVisible && $0.title == "effects" }! }

func rounded(_ value: CGFloat) -> Int { Int(value.rounded()) }

/// The window as the screen shows it, one pixel per point, from its top left corner.
func shot(_ name: String, of window: NSWindow) -> NSBitmapImageRep {
    let path = "\(shots)/\(section)-\(name).png"
    func capture(_ arguments: [String]) -> Data? {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
        task.arguments = arguments + [path]
        try! task.run()
        task.waitUntilExit()
        return try? Data(contentsOf: URL(fileURLWithPath: path))
    }
    try? FileManager.default.removeItem(atPath: path)
    if let data = capture(["-x", "-o", "-l\(window.windowNumber)"]) {
        return NSBitmapImageRep(data: data)!
    }
    // pearOS does not capture one window yet: the screen, cut to the window's frame
    let screen = NSBitmapImageRep(data: capture(["-x"])!)!
    let scale = CGFloat(screen.pixelsWide) / NSScreen.screens[0].frame.width
    let frame = window.frame
    let cut = CGRect(x: frame.minX, y: NSScreen.screens[0].frame.maxY - frame.maxY, width: frame.width, height: frame.height)
    return NSBitmapImageRep(cgImage: screen.cgImage!.cropping(to: cut.applying(CGAffineTransform(scaleX: scale, y: scale)))!)
}

func pixel(_ image: NSBitmapImageRep, _ window: NSWindow, _ point: CGPoint) -> (Double, Double, Double) {
    let scale = CGFloat(image.pixelsWide) / window.frame.width
    let color = image.colorAt(x: Int(point.x * scale), y: Int(point.y * scale))!.usingColorSpace(.sRGB)!
    return (color.redComponent, color.greenComponent, color.blueComponent)
}

/// How many points of the window have a colour that `test` accepts.
func count(_ image: NSBitmapImageRep, _ window: NSWindow, _ test: ((Double, Double, Double)) -> Bool) -> Int {
    var n = 0
    for y in 0..<Int(window.frame.height) {
        for x in 0..<Int(window.frame.width) where test(pixel(image, window, CGPoint(x: x, y: y))) { n += 1 }
    }
    return n
}

/// The screen point of a place in the content of a window, from the top left, as CGEvent counts.
func screenPoint(_ window: NSWindow, _ point: CGPoint) -> CGPoint {
    let onScreen = window.convertPoint(toScreen: NSPoint(x: point.x, y: window.contentLayoutRect.maxY - point.y))
    return CGPoint(x: onScreen.x, y: NSScreen.screens[0].frame.maxY - onScreen.y)
}

func key(_ code: CGKeyCode) {
    for down in [true, false] {
        CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: down)?.post(tap: .cghidEventTap)
    }
}

/// Moves the real pointer: down at `from`, over to `to`, up.
func drag(_ window: NSWindow, from: CGPoint, to: CGPoint) {
    let a = screenPoint(window, from), b = screenPoint(window, to)
    // EFFECTS_HAND: something outside moves the pointer (pearOS: events an application posts do not start a drag)
    if ProcessInfo.processInfo.environment["EFFECTS_HAND"] != nil {
        fputs("drag \(rounded(a.x)) \(rounded(a.y)) \(rounded(b.x)) \(rounded(b.y))\n", stderr)
        return
    }
    DispatchQueue.global().async {
        func post(_ type: CGEventType, _ point: CGPoint) {
            CGEvent(mouseEventSource: nil, mouseType: type, mouseCursorPosition: point, mouseButton: .left)?.post(tap: .cghidEventTap)
            usleep(useconds_t(30000 * slow))
        }
        post(.mouseMoved, a)
        post(.leftMouseDown, a)
        for i in 1...20 {
            let t = CGFloat(i) / 20
            post(.leftMouseDragged, CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t))
        }
        usleep(useconds_t(300000 * slow))
        post(.leftMouseUp, b)
    }
}

// MARK: - TextRenderer

struct Marked: TextAttribute {
    var name: String
}

var reported = Set<String>()

/// The first time only.  The drawing of the renderers is told sorted at the end: the order of two texts is not fixed.
func once(_ line: String) {
    if reported.insert(line).inserted && section != "text" { say(line) }
}

struct Report: TextRenderer {
    var padding: CGFloat = 0
    var extra: CGFloat = 0

    var displayPadding: EdgeInsets { EdgeInsets(top: padding, leading: padding, bottom: padding, trailing: padding) }

    func sizeThatFits(proposal: ProposedViewSize, text: TextProxy) -> CGSize {
        let size = text.sizeThatFits(proposal)
        return CGSize(width: size.width + extra, height: size.height)
    }

    func draw(layout: Text.Layout, in context: inout GraphicsContext) {
        once("lines \(layout.count) truncated \(layout.isTruncated)")
        for (l, line) in layout.enumerated() {
            let bounds = line.typographicBounds
            once("line \(l): runs \(line.count) origin \(rounded(line.origin.x)),\(rounded(line.origin.y)) width \(rounded(bounds.width)) ascent \(String(format: "%.2f", bounds.ascent)) descent \(String(format: "%.2f", bounds.descent)) leading \(String(format: "%.2f", bounds.leading))")
            for (r, run) in line.enumerated() {
                once("line \(l) run \(r): glyphs \(run.count) marked \(run[Marked.self]?.name ?? "-") first character \(run.characterIndices.first.map { "\($0.distance(to: run.characterIndices.last!))" } ?? "-") x \(rounded(run.typographicBounds.origin.x)) width \(rounded(run.typographicBounds.width))")
                if run[Marked.self] != nil {
                    context.fill(Path(run.typographicBounds.rect), with: .color(.red))
                }
            }
            if l == 0 { context.draw(line) }
            if l == 1 {
                for run in line {
                    for (g, slice) in run.enumerated() where g % 2 == 0 { context.draw(slice) }
                }
            }
        }
        context.fill(Path(CGRect(x: -padding, y: -padding, width: 4, height: 4)), with: .color(.blue))
    }
}

struct TextSection: View {
    @State private var size = CGSize.zero

    var body: some View {
        VStack(alignment: .leading, spacing: 30) {
            (Text("Hello ") + Text("marked").customAttribute(Marked(name: "m")) + Text(" world, and a second line of text here"))
                .font(.system(size: 20))
                .foregroundStyle(.black)
                .textRenderer(Report(padding: 6, extra: 40))
                .frame(width: 260, alignment: .leading)
            Text("one two three four five six seven eight nine ten eleven twelve")
                .lineLimit(1)
                .textRenderer(Report())
                .background(GeometryReader { proxy in Color.clear.onAppear { size = proxy.size } })
                .frame(width: 150)
        }
        .padding(30)
        .frame(width: 400, height: 260, alignment: .topLeading)
        .background(Color.white)
        .onAppear {
            steps([{
                for line in reported.sorted() { say(line) }
                say("size of the second \(rounded(size.width))x\(rounded(size.height))")
                let image = shot("window", of: mainWindow)
                say("red \(count(image, mainWindow, { $0.0 > 0.8 && $0.1 < 0.4 && $0.2 < 0.4 }) / 100)00 blue \(count(image, mainWindow, { $0.2 > 0.8 && $0.0 < 0.3 && $0.1 < 0.6 }) > 20) dark \(count(image, mainWindow, { $0.0 < 0.3 && $0.1 < 0.3 && $0.2 < 0.3 }) / 200)")
            }])
        }
    }
}

// MARK: - glass

struct Stripes: View {
    var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<30) { i in (i % 2 == 0 ? Color.black : Color.white).frame(height: 10) }
        }
    }
}

struct GlassSection: View {
    var body: some View {
        ZStack(alignment: .topLeading) {
            Stripes()
            pair(10).offset(x: 20, y: 0)
            GlassEffectContainer(spacing: 40) { pair(10) }.offset(x: 20, y: 100)
            GlassEffectContainer(spacing: 4) { pair(60) }.offset(x: 250, y: 0)
            GlassEffectContainer { pair(2) }.offset(x: 250, y: 100)
            GlassEffectContainer { pair(6) }.offset(x: 20, y: 200)
            GlassEffectContainer { pair(14) }.offset(x: 250, y: 200)
        }
        .frame(width: 500, height: 300, alignment: .topLeading)
        .onAppear {
            steps([{}, {
                let window = mainWindow
                let image = shot("window", of: window)
                let titled = top(window)
                // the stripes between two shapes: unchanged where there is no glass
                func stripes(_ x: CGFloat, _ y: CGFloat) -> String {
                    let dark = pixel(image, window, CGPoint(x: x, y: titled + y + 45)).0
                    let light = pixel(image, window, CGPoint(x: x, y: titled + y + 35)).0
                    return light - dark > 0.9 ? "stripes" : "glass"
                }
                say("between, no container: \(stripes(105, 0))")
                say("between, container 40: \(stripes(105, 100))")
                say("between 60 apart, container 4: \(stripes(360, 0))")
                say("between 2 apart, container: \(stripes(331, 100))")
                say("between 6 apart, container: \(stripes(103, 200))")
                say("between 14 apart, container: \(stripes(337, 200))")
                say("inside a shape: \(stripes(60, 0)) \(stripes(60, 100))")
            }])
        }
    }

    func pair(_ gap: CGFloat) -> some View {
        HStack(spacing: gap) {
            ForEach(0..<2) { _ in Color.clear.frame(width: 80, height: 80).glassEffect(.clear, in: RoundedRectangle(cornerRadius: 30)) }
        }
    }
}

// MARK: - navigation split view styles

struct Column: View {
    var name: String
    var body: some View {
        GeometryReader { proxy in
            Color.clear.onAppear {
                later(1.5) {
                    let frame = proxy.frame(in: .global)
                    say("\(name): x \(rounded(frame.minX)) width \(rounded(frame.width))")
                }
            }
        }
    }
}

struct SplitSection: View {
    var body: some View {
        Group {
            switch words.last {
            case "balanced": split.navigationSplitViewStyle(.balanced)
            case "prominentDetail": split.navigationSplitViewStyle(.prominentDetail)
            default: split.navigationSplitViewStyle(.automatic)
            }
        }
        .frame(width: 600, height: 300)
        .onAppear {
            steps([{}, {
                let window = mainWindow
                say("toolbar \(window.toolbar?.items.count ?? 0)")
                NSApp.sendAction(#selector(NSSplitViewController.toggleSidebar(_:)), to: nil, from: nil)
            }, {
                _ = shot("toggled", of: mainWindow)
            }, {
                for split in subviews(mainWindow.contentView!).compactMap({ $0 as? NSSplitView }) {
                    say("split: \(split.arrangedSubviews.map { "\(rounded($0.frame.minX))+\(rounded($0.frame.width))\(split.isSubviewCollapsed($0) || $0.isHidden ? " collapsed" : "")" })")
                }
            }])
        }
    }

    var split: some View {
        NavigationSplitView {
            Column(name: "sidebar")
        } detail: {
            Column(name: "detail")
        }
    }
}

// MARK: - search tokens

struct Token: Identifiable, Hashable {
    var name: String
    var id: String { name }
}

struct TokenSection: View {
    @State private var text = "abc"
    @State private var tokens = [Token(name: "Swift"), Token(name: "Mac")]
    @State private var presented = false

    var body: some View {
        Text("tokens")
            .frame(width: 600, height: 200)
            .searchable(text: $text, editableTokens: $tokens, isPresented: $presented) { token in
                Text(token.wrappedValue.name)
            }
            .onChange(of: tokens) { say("tokens: \(tokens.map(\.name))") }
            .onChange(of: text) { say("text: '\(text)'") }
            .onAppear {
                steps([{}, { show() }, {
                    guard let field = field else { return }
                    mainWindow.makeFirstResponder(field)
                }, {
                    guard let editor = field?.currentEditor() as? NSTextView else { return say("no editor") }
                    editor.moveToBeginningOfDocument(nil)
                    editor.moveToEndOfDocument(nil)
                    for _ in 0..<4 { editor.deleteBackward(nil) }
                    show()
                }, {}])
            }
    }

    var field: NSSearchField? {
        (mainWindow.toolbar?.items.compactMap { $0 as? NSSearchToolbarItem }.first)?.searchField
    }

    func show() {
        guard let field = field else { return say("no search field") }
        var attachments = 0
        let string = field.attributedStringValue
        string.enumerateAttribute(.attachment, in: NSRange(location: 0, length: string.length)) { value, _, _ in
            if let value = value as? NSTextAttachment {
                attachments += 1
                _ = value
            }
        }
        say("field attachments \(attachments) length \(string.length) value '\(field.stringValue.unicodeScalars.map { $0.value > 127 ? "#" : String($0) }.joined())'")
        _ = shot("field", of: mainWindow)
    }
}

// MARK: - drag and drop

final class Drops: DropDelegate {
    func validateDrop(info: DropInfo) -> Bool { once("delegate validate \(info.hasItemsConforming(to: [.plainText]))"); return true }
    func dropEntered(info: DropInfo) { once("delegate entered") }
    func dropExited(info: DropInfo) { once("delegate exited") }
    func performDrop(info: DropInfo) -> Bool {
        say("delegate drop at \(rounded(info.location.x / 10))0,\(rounded(info.location.y / 10))0")
        info.itemProviders(for: [.plainText]).first?.loadObject(ofClass: NSString.self) { value, _ in
            DispatchQueue.main.async { say("delegate got \(value as? String ?? "-")") }
        }
        return true
    }
}

/// How often the data of an `onDrag` was asked for.
var asks = 0

struct DragSection: View {
    // the data names it: does a drag after a change of state get new data?
    @State private var version = 1

    var body: some View {
        // read here, so that a change updates the view
        let named = version
        return HStack(spacing: 20) {
            VStack(spacing: 20) {
                Color.green.frame(width: 100, height: 80).draggable("by draggable")
                Color.yellow.frame(width: 100, height: 80).onDrag {
                    asks += 1
                    say("onDrag asked \(asks)")
                    return NSItemProvider(object: "by onDrag, version \(named), asked \(asks)" as NSString)
                }
            }
            Color.gray.frame(width: 120, height: 180).onDrop(of: [.plainText], delegate: Drops())
            Color.blue.frame(width: 120, height: 180)
                .dropDestination(for: String.self) { items, location in
                    say("destination got \(items) at \(rounded(location.x / 10))0,\(rounded(location.y / 10))0")
                    return true
                } isTargeted: { once("destination targeted \($0)") }
        }
        .frame(width: 440, height: 220)
        .onAppear {
            let green = CGPoint(x: 80, y: 60), yellow = CGPoint(x: 80, y: 160)
            let gray = CGPoint(x: 210, y: 110), blue = CGPoint(x: 350, y: 110)
            steps([{ drag(mainWindow, from: green, to: blue) }, {}, {}, { say("-") },
                   { drag(mainWindow, from: yellow, to: blue) }, {}, {}, { say("-") },
                   { drag(mainWindow, from: yellow, to: gray) }, {}, {}, { say("-") },
                   { drag(mainWindow, from: green, to: gray) }, {}, {}, { say("-") },
                   { drag(mainWindow, from: yellow, to: blue) }, {}, {}, { say("-"); version = 2 },
                   { drag(mainWindow, from: yellow, to: blue) }, {}, {}, { say("-") },
                   { drag(mainWindow, from: yellow, to: blue) }, {}, {}])
        }
    }
}

// MARK: - fileExporter

struct Document: FileDocument {
    static var readableContentTypes: [UTType] { [.plainText] }
    var text: String
    init(text: String) { self.text = text }
    init(configuration: ReadConfiguration) throws { text = "" }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(text.utf8))
    }
}

struct ExportSection: View {
    @State private var presented = false

    var body: some View {
        Text("export")
            .frame(width: 600, height: 400)
            .fileExporter(isPresented: $presented, document: Document(text: "exported text"), contentType: .plainText, defaultFilename: "effects-export") { result in
                switch result {
                case let .success(url):
                    say("exported \(url.lastPathComponent): \((try? String(contentsOf: url, encoding: .utf8)) ?? "-")")
                    try? FileManager.default.removeItem(at: url)
                case let .failure(error):
                    say("failed \((error as NSError).code)")
                }
            }
            .onChange(of: presented) { say("presented \(presented)") }
            .onAppear {
                steps([{ presented = true }, {}, {
                    let panel = mainWindow.attachedSheet as? NSSavePanel
                    say("sheet is a save panel \(panel != nil)")
                    say("name \(panel?.nameFieldStringValue ?? "-") prompt \(panel?.prompt ?? "-") types \(panel?.allowedContentTypes.map(\.identifier) ?? []) hidden extension \(panel?.isExtensionHidden ?? false) creates folders \(panel?.canCreateDirectories ?? false)")
                    panel?.directoryURL = URL(fileURLWithPath: NSTemporaryDirectory())
                }, {}, {
                    key(36)
                }, {}, {}, { presented = true }, {}, {
                    key(53)
                }, {}])
            }
    }
}

// MARK: - pinch

/// A trackpad's pinch: a gesture event of the kind "zoom" with its phase and how much it grew.
func pinch(_ window: NSWindow, phase: Int64, by amount: Double) {
    guard let event = CGEvent(source: nil) else { return }
    event.type = CGEventType(rawValue: 29)!
    event.location = screenPoint(window, CGPoint(x: 100, y: 100))
    event.setIntegerValueField(CGEventField(rawValue: 110)!, value: 8)
    event.setDoubleValueField(CGEventField(rawValue: 113)!, value: amount)
    event.setIntegerValueField(CGEventField(rawValue: 132)!, value: phase)
    event.post(tap: .cghidEventTap)
}

struct PinchSection: View {
    var body: some View {
        Color.green
            .frame(width: 200, height: 200)
            .gesture(MagnificationGesture()
                .onChanged { say("changed \(String(format: "%.2f", $0))") }
                .onEnded { say("ended \(String(format: "%.2f", $0))") })
            .onAppear {
                let window = { mainWindow }
                NSEvent.addLocalMonitorForEvents(matching: .magnify) {
                    say("event magnify \(String(format: "%.2f", $0.magnification)) phase \($0.phase.rawValue)")
                    return $0
                }
                steps([{
                           window().makeKeyAndOrderFront(nil)
                           NSApp.activate(ignoringOtherApps: true)
                           CGEvent(mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: screenPoint(window(), CGPoint(x: 100, y: 100)), mouseButton: .left)?.post(tap: .cghidEventTap)
                       }, { say("active \(NSApp.isActive) key \(window().isKeyWindow)") },
                       { pinch(window(), phase: 1, by: 0) },
                       { pinch(window(), phase: 2, by: 0.25) },
                       { pinch(window(), phase: 2, by: 0.25) },
                       { pinch(window(), phase: 4, by: 0) }, {}])
            }
    }
}

// MARK: - swipe actions

/// Two fingers over a view, `delta` points to the side in all.
func swipe(_ window: NSWindow, at point: CGPoint, by delta: Int32) {
    let location = screenPoint(window, point)
    CGWarpMouseCursorPosition(location)
    DispatchQueue.global().async {
        usleep(useconds_t(200000 * slow))
        for i in -1...11 {
            // may begin, began, changed, ended
            let phase: Int64 = i < 0 ? 128 : i == 0 ? 1 : i == 11 ? 4 : 2
            guard let event = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 2, wheel1: 0,
                                      wheel2: phase == 4 || phase == 128 ? 0 : delta / 5, wheel3: 0) else { continue }
            event.location = location
            event.setIntegerValueField(.scrollWheelEventScrollPhase, value: phase)
            event.setIntegerValueField(.scrollWheelEventIsContinuous, value: 1)
            event.post(tap: .cghidEventTap)
            usleep(useconds_t(30000 * slow))
        }
    }
}

struct SwipeSection: View {
    var body: some View {
        List {
            ForEach(["first", "second", "third"], id: \.self) { name in
                Text(name)
                    .frame(height: 40)
                    .swipeActions {
                        Button("Delete", role: .destructive) { say("delete \(name)") }
                    }
                    .swipeActions(edge: .leading) {
                        Button("Flag") { say("flag \(name)") }.tint(.green)
                    }
            }
        }
        .frame(width: 400, height: 220)
        .onAppear {
            func show(_ when: String) {
                let image = shot(when, of: mainWindow)
                say("\(when): red \(count(image, mainWindow, { $0.0 > 0.8 && $0.1 < 0.5 && $0.2 < 0.5 }) > 500) green \(count(image, mainWindow, { $0.1 > 0.6 && $0.0 < 0.5 && $0.2 < 0.6 }) > 500)")
            }
            func row() -> CGPoint {
                guard let table = subviews(mainWindow.contentView!).compactMap({ $0 as? NSTableView }).first else {
                    return CGPoint(x: 200, y: 30)
                }
                let rect = table.convert(table.rect(ofRow: 1), to: nil)
                return CGPoint(x: rect.midX, y: mainWindow.contentLayoutRect.maxY - rect.midY)
            }
            steps([{ show("before") }, { swipe(mainWindow, at: row(), by: -120) }, {}, { show("to the left") },
                   { swipe(mainWindow, at: row(), by: 120) }, {}, { swipe(mainWindow, at: row(), by: 120) }, {}, { show("to the right") }])
        }
    }
}

// MARK: - SidebarCommands and windowShouldClose

struct CommandsSection: View {
    var body: some View {
        NavigationSplitView {
            Text("side")
        } detail: {
            Text("detail")
        }
        .frame(width: 500, height: 250)
        .onAppear {
            func collapsed() -> String {
                let split = subviews(mainWindow.contentView!).compactMap { $0 as? NSSplitView }.first
                guard let first = split?.arrangedSubviews.first else { return "-" }
                // ours takes the hidden column out
                return "\(split!.arrangedSubviews.count < 2 || split!.isSubviewCollapsed(first) || first.isHidden || first.frame.width < 1 || first.frame.maxX <= 0)"
            }
            func items() -> [NSMenuItem] {
                (NSApp.mainMenu?.items ?? []).compactMap(\.submenu).flatMap { menu -> [NSMenuItem] in
                    menu.update()
                    return menu.items
                }.filter { $0.title.contains("Sidebar") }
            }
            func perform() {
                guard let item = items().first, let menu = item.menu else { return say("no item") }
                menu.performActionForItem(at: menu.index(of: item))
            }
            steps([{
                mainWindow.makeKeyAndOrderFront(nil)
                NSApp.activate(ignoringOtherApps: true)
            }, {
                for item in items() {
                    say("item '\(item.title)' in \(item.menu?.title ?? "-") key \(item.keyEquivalent) modifiers \(item.keyEquivalentModifierMask.rawValue)")
                }
                say("collapsed \(collapsed())")
                perform()
            }, {}, { say("collapsed \(collapsed())"); perform() }, {}, { say("collapsed \(collapsed())") }, {
                mainWindow.performClose(nil)
            }, {
                say("visible after the first close \(NSApp.windows.contains { $0.isVisible && $0.title == "effects" })")
                mainWindow.performClose(nil)
            }, {
                say("visible after the second close \(NSApp.windows.contains { $0.isVisible && $0.title == "effects" })")
            }])
        }
    }
}

final class Delegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
}

var closes = 0

@main
struct Program: App {
    @NSApplicationDelegateAdaptor(Delegate.self) private var delegate

    init() {
        setvbuf(stdout, nil, _IONBF, 0)
        NSApplication.shared.setActivationPolicy(.regular)
        later(60) { say("timeout"); exit(1) }
    }

    var body: some Scene {
        WindowGroup("effects") {
            root.onAppear { later(0.5) { NSApp.activate(ignoringOtherApps: true) } }
        }
        .windowResizability(.contentSize)
        .commands { SidebarCommands() }
        .windowShouldClose {
            closes += 1
            say("windowShouldClose \(closes)")
            return closes > 1
        }
    }

    @ViewBuilder var root: some View {
        switch section {
        case "glass": GlassSection()
        case "split": SplitSection()
        case "tokens": TokenSection()
        case "drag": DragSection()
        case "export": ExportSection()
        case "pinch": PinchSection()
        case "swipe": SwipeSection()
        case "commands": CommandsSection()
        default: TextSection()
        }
    }
}
