// Alert, help link, disclosure groups, list of a tree, blend modes and others: what the program sees.  Built against
// Apple's SwiftUI (swiftc), run on Apple's and, unchanged, on ours; the outputs are compared.  See run.sh.
import AppKit
import SwiftUI

struct Failure: LocalizedError {
    var errorDescription: String? { "It failed" }
}

struct Item: Identifiable {
    var id: String
    var children: [Item]?
}

final class Model: ObservableObject {
    @Published var alert = false
    @Published var item: Item?
    @Published var failed = false
    @Published var expanded = false
    @Published var query = ""
    @Published var searching = false
    @Published var offset = false
}

var appeared: [String] = []
var sizes: [String: String] = [:]

struct Root: View {
    @ObservedObject var model: Model

    var body: some View {
        VStack(spacing: 0) {
            HelpLink { print("action: help") }
            .alert(isPresented: $model.alert) {
                Alert(title: Text("Erase?"), message: Text("All of it."),
                      primaryButton: .destructive(Text("Erase")) { print("action: erase") },
                      secondaryButton: .cancel())
            }
            DisclosureGroup("More", isExpanded: $model.expanded) {
                Text("inside").onAppear { appeared.append("inside") }
            }
            // legacy alerts on siblings: Apple honours only the outermost one of a view and its ancestors
            .alert(item: $model.item) { item in
                Alert(title: Text(item.id), dismissButton: .default(Text("Fine")) { print("action: fine") })
            }
            List([Item(id: "leaf"), Item(id: "branch", children: [Item(id: "child")])], children: \.children) { item in
                Text(item.id).onAppear { appeared.append(item.id) }
            }
            .alternatingRowBackgrounds()
            .frame(height: 100)
            ScrollView(.horizontal) {
                Color.clear.frame(height: 4)
                    .containerRelativeFrame(.horizontal) { length, _ in length / 2 }
                    .background(GeometryReader { proxy in report("half", proxy.size) })
            }
            .frame(width: 300, height: 20)
            Color.clear
                .frame(width: 50, height: 10)
                .alignmentGuide(.leading) { _ in 5 }
                .allowsHitTesting(false)
                .background(GeometryReader { proxy in report("guided", proxy.size) })
        }
        .alert(isPresented: $model.failed, error: Failure()) {
            Button("Retry") { print("action: retry") }
        }
        .searchable(text: $model.query, isPresented: $model.searching)
        .frame(width: 400, height: 300)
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
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 400, height: 300),
                      styleMask: [.titled], backing: .buffered, defer: false)
window.contentView = NSHostingView(rootView: Root(model: model))
window.makeKeyAndOrderFront(nil)
app.activate(ignoringOtherApps: true)

func dialog(_ press: String) {
    guard let content = window.attachedSheet?.contentView else {
        print("no dialog")
        return
    }
    let views = subviews(content)
    let texts = views.compactMap { ($0 as? NSTextField)?.stringValue }.filter { !$0.isEmpty }
    print("dialog texts: \(texts.sorted())")
    let buttons = views.compactMap { $0 as? NSButton }.filter { !$0.title.isEmpty && !$0.isHidden }
    print("dialog buttons: \(buttons.map(\.title).sorted())")
    buttons.first { $0.title == press }?.performClick(nil)
}

step(4) {
    print("appeared: \(appeared.sorted())")
    print("guided: \(sizes["guided"] ?? "-")")
    print("half of the scroll view: \(sizes["half"] ?? "-")")
    let help = subviews(window.contentView!).compactMap { $0 as? NSButton }.first { $0.bezelStyle == .helpButton }
    print("help button: \(help != nil)")
    help?.performClick(nil)
}
step(1) { model.expanded = true }
step(2) { print("expanded, appeared: \(appeared.sorted())") }
step(0) { model.alert = true }
step(3) { dialog("Erase") }
step(2) { print("open: \(window.attachedSheet != nil), isPresented: \(model.alert)") }
step(0) { model.item = Item(id: "Named") }
step(3) { dialog("Fine") }
step(2) { print("open: \(window.attachedSheet != nil), item: \(model.item?.id ?? "-")") }
step(0) { model.failed = true }
step(3) { dialog("Retry") }
step(2) { print("open: \(window.attachedSheet != nil), isPresented: \(model.failed)") }
step(0) {
    let modes: [BlendMode] = [.normal, .screen, .destinationOut, .plusLighter]
    for mode in modes {
        switch mode {
        case .normal: print("blend: normal")
        case .screen: print("blend: screen")
        case .destinationOut: print("blend: destinationOut")
        case .plusLighter: print("blend: plusLighter")
        default: print("blend: other")
        }
    }
    print("row behaviours differ: \(AlternatingRowBackgroundBehavior.enabled != .disabled)")
    print("edge styles differ: \(ScrollEdgeEffectStyle.soft != .hard)")
}
func searchField() -> NSSearchField? {
    window.toolbar?.items.compactMap { ($0 as? NSSearchToolbarItem)?.searchField }.first
}
func hasKeyboard() -> Bool {
    searchField().map { $0.currentEditor() != nil } ?? false
}
step(0) { model.searching = true }
step(2) { print("search presented: field \(searchField() != nil), keyboard \(hasKeyboard())") }
step(0) { model.searching = false }
step(2) { print("search dismissed: keyboard \(hasKeyboard()), isPresented \(model.searching)") }
step(0) { if let field = searchField() { window.makeFirstResponder(field) } }
step(2) { print("field clicked: isPresented \(model.searching)") }
run(0)
app.run()
