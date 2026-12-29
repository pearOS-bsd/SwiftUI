// searchable, confirmationDialog, inspector, ShareLink, NSHostingMenu, onSubmit: what the program sees in AppKit.  Built
// against Apple's SwiftUI (swiftc) and run on Apple's and, unchanged, on ours; the outputs are compared.  See run.sh.
import AppKit
import SwiftUI

final class Model: ObservableObject {
    @Published var query = ""
    @Published var name = ""
    @Published var confirm = false
    @Published var inspector = false
}

var sizes: [String: String] = [:]

struct Values: View {
    @Environment(\.defaultMinListRowHeight) private var row
    @Environment(\.defaultMinListHeaderHeight) private var header
    @Environment(\.sidebarRowSize) private var sidebar
    @Environment(\.badgeProminence) private var badge
    @Environment(\.undoManager) private var undo
    @Environment(\.isSearching) private var searching

    var body: some View {
        let _ = (values = "row \(row), header \(String(describing: header)), sidebar \(sidebar), "
            + "badge standard \(badge == .standard), undo manager \(undo != nil)")
        let _ = (isSearching = searching)
        Color.clear.frame(height: 1)
    }
}

var values = ""
var isSearching = false

struct Root: View {
    @ObservedObject var model: Model

    var body: some View {
        VStack {
            TextField("name", text: $model.name)
                .onSubmit { print("action: name submitted \(model.name)") }
                .frame(width: 200)
            Values()
            GeometryReader { proxy in
                report("main", proxy.size)
            }
        }
        .inspector(isPresented: $model.inspector) {
            GeometryReader { proxy in
                report("inspector", proxy.size)
            }
        }
        .searchable(text: $model.query, prompt: "Find it")
        .onSubmit(of: .search) { print("action: search submitted \(model.query)") }
        .confirmationDialog("Remove the item?", isPresented: $model.confirm) {
            Button("Remove", role: .destructive) { print("action: remove") }
            Button("Archive") { print("action: archive") }
        } message: {
            Text("It goes away.")
        }
        .frame(width: 600, height: 300)
    }

    func report(_ name: String, _ size: CGSize) -> Color {
        sizes[name] = "\(Int(size.width))x\(Int(size.height))"
        return Color.clear
    }
}

func subviews(_ view: NSView) -> [NSView] {
    view.subviews.flatMap { [$0] + subviews($0) }
}

var steps: [(Double, () -> Void)] = []
func step(_ seconds: Double, _ work: @escaping () -> Void) {
    steps.append((seconds, work))
}

func run(_ index: Int) {
    guard index < steps.count else { exit(0) }
    DispatchQueue.main.asyncAfter(deadline: .now() + steps[index].0) {
        steps[index].1()
        run(index + 1)
    }
}

setvbuf(stdout, nil, _IONBF, 0)
let app = NSApplication.shared
app.setActivationPolicy(.regular)
let model = Model()
let window = NSWindow(
    contentRect: NSRect(x: 100, y: 100, width: 600, height: 300),
    styleMask: [.titled], backing: .buffered, defer: false
)
window.contentView = NSHostingView(rootView: Root(model: model))
window.makeKeyAndOrderFront(nil)
app.activate(ignoringOtherApps: true)

func searchItem() -> NSSearchToolbarItem? {
    window.toolbar?.items.compactMap { $0 as? NSSearchToolbarItem }.first
}

func type(_ text: String, into field: NSTextField) {
    window.makeFirstResponder(field)
    (field.currentEditor() as? NSTextView)?.insertText(text, replacementRange: NSRange(location: NSNotFound, length: 0))
}

func pressReturn(_ field: NSTextField) {
    (field.currentEditor() as? NSTextView)?.doCommand(by: #selector(NSResponder.insertNewline(_:)))
}

step(4) {
    print("toolbar: \(window.toolbar != nil), search item: \(searchItem() != nil)")
    print("search placeholder: \(searchItem()?.searchField.placeholderString ?? "-")")
}
step(1) { if let field = searchItem()?.searchField { type("abc", into: field) } }
step(1) { print("query: \(model.query), searching: \(isSearching)") }
step(0) { print("environment: \(values)") }
step(1) { if let field = searchItem()?.searchField { pressReturn(field) } }
step(1) { model.query = "xyz" }
step(1) { print("field: \(searchItem()?.searchField.stringValue ?? "-")") }
step(1) {
    let field = subviews(window.contentView!).compactMap { $0 as? NSTextField }.first { $0.isEditable }
    print("name field: \(field != nil)")
    if let field {
        type("bob", into: field)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { pressReturn(field) }
    }
}
step(2) { model.inspector = true }
step(2) {
    print("with inspector: main \(sizes["main"] ?? "-"), inspector \(sizes["inspector"] ?? "-")")
    model.inspector = false
}
step(2) {
    print("without: main \(sizes["main"] ?? "-")")
    model.confirm = true
}
step(3) {
    guard let content = window.attachedSheet?.contentView else {
        print("no dialog")
        return
    }
    let views = subviews(content)
    let texts = views.compactMap { ($0 as? NSTextField)?.stringValue }.filter { !$0.isEmpty }
    print("dialog texts: \(texts.sorted())")
    let buttons = views.compactMap { $0 as? NSButton }.filter { !$0.title.isEmpty && !$0.isHidden }
    print("dialog buttons: \(buttons.map(\.title).sorted())")
    buttons.first { $0.title == "Archive" }?.performClick(nil)
}
step(2) { print("dialog open: \(window.attachedSheet != nil), isPresented: \(model.confirm)") }
step(1) {
    let link = NSHostingView(rootView: ShareLink(item: URL(string: "https://example.org")!))
    print("share link size: \(Int(link.fittingSize.width))x\(Int(link.fittingSize.height))")
    let titled = NSHostingView(rootView: ShareLink("Send", item: URL(string: "https://example.org")!))
    print("titled share link size: \(Int(titled.fittingSize.width))x\(Int(titled.fittingSize.height))")
}
step(1) {
    let plain = NSHostingView(rootView: Button {} label: { Label("Share…", systemImage: "square.and.arrow.up") })
    print("label button size: \(Int(plain.fittingSize.width))x\(Int(plain.fittingSize.height))")
    let label = NSHostingView(rootView: Label("Share…", systemImage: "square.and.arrow.up"))
    print("label size: \(Int(label.fittingSize.width))x\(Int(label.fittingSize.height))")
    let text = NSHostingView(rootView: Button("Send") {})
    print("text button size: \(Int(text.fittingSize.width))x\(Int(text.fittingSize.height))")
}
step(1) {
    let menu = NSHostingMenu(rootView: Group {
        Button("First") { print("action: first") }
        Divider()
        Button("Second") {}
    })
    menu.update()
    print("menu: \(menu.items.map { $0.isSeparatorItem ? "-" : $0.title })")
    if menu.numberOfItems > 0 { menu.performActionForItem(at: 0) }
}
step(2) { exit(0) }
run(0)
app.run()
