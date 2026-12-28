// Container cases, written once; build.sh makes a second copy with X names that uses the pearOS views.
import SwiftUI

struct Item: Identifiable {
    var id: Int
    var name: String
    var size: String
}

let items = [Item(id: 0, name: "alpha", size: "1"), Item(id: 1, name: "beta", size: "22")]

func pane(_ id: String) -> some View { Color.blue.mark(id) }

@MainActor func cases() -> [(String, AnyView)] {
    [
        ("tabs", AnyView(TabView {
            pane("first").tabItem { Text("One") }
            pane("second").tabItem { Text("Two") }
        })),
        ("tabs-selected-second", AnyView(TabView(selection: .constant(2)) {
            pane("first").tabItem { Text("One") }.tag(1)
            pane("second").tabItem { Text("Two") }.tag(2)
        })),
        ("tabs-nested", AnyView(VStack(spacing: 0) {
            Color.red.frame(height: 40)
            TabView {
                pane("nested").tabItem { Text("One") }
                pane("other").tabItem { Text("Two") }
            }
        })),
        ("split-2", AnyView(NavigationSplitView { pane("sidebar") } detail: { pane("detail") })),
        ("split-3", AnyView(NavigationSplitView { pane("sidebar") } content: { pane("content") } detail: { pane("detail") })),
        ("split-width", AnyView(NavigationSplitView {
            pane("sidebar").navigationSplitViewColumnWidth(220)
        } detail: { pane("detail") })),
        ("split-detail-only", AnyView(NavigationSplitView(columnVisibility: .constant(.detailOnly)) {
            pane("sidebar")
        } detail: { pane("detail") })),
        ("stack-root", AnyView(NavigationStack { pane("root") })),
        ("stack-path", AnyView(NavigationStack(path: .constant([3])) {
            pane("root").navigationDestination(for: Int.self) { _ in pane("pushed") }
        })),
        ("table", AnyView(Table(items) {
            TableColumn("Name") { Text($0.name).mark("name\($0.id)") }
            TableColumn("Size") { Text($0.size).mark("size\($0.id)") }.width(60)
        })),
    ]
}
