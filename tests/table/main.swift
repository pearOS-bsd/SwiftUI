// A sortable Table with column customization as the program sees it in AppKit: the columns, and what a header sort
// does to sortOrder.  See run.sh.
import AppKit
import SwiftUI

struct Item: Identifiable {
    var id: Int
    var name: String
    var size: Int
}

func say(_ line: String) {
    print(line)
    fflush(stdout)
}

func find(_ view: NSView) -> NSTableView? {
    if let table = view as? NSTableView { return table }
    for child in view.subviews {
        if let table = find(child) { return table }
    }
    return nil
}

struct Primary: View {
    @State private var order = [KeyPathComparator(\Item.name)]
    @State private var selection = Set<Int>()
    @AppStorage("tableColumns") private var columns = TableColumnCustomization<Item>()

    let items = [Item(id: 1, name: "b", size: 1), Item(id: 2, name: "a", size: 2)]

    func describe(_ comparators: [KeyPathComparator<Item>]) -> String {
        comparators.map { ($0.keyPath == \Item.name ? "name" : "size") + ($0.order == .forward ? "+" : "-") }
            .joined(separator: " ")
    }

    var body: some View {
        Table(items.sorted(using: order), selection: $selection, sortOrder: $order, columnCustomization: $columns) {
            TableColumn("Name", value: \Item.name).customizationID("name")
            TableColumn("Size", value: \Item.size) { Text("\($0.size)") }.customizationID("size")
        }
        .tableStyle(.inset(alternatesRowBackgrounds: true))
        .frame(width: 400, height: 200)
        .onChange(of: order) { say("sortOrder " + describe(order)) }
        .task {
            try? await Task.sleep(for: .seconds(3))
            guard let content = NSApp.windows.first(where: { $0.isVisible })?.contentView, let table = find(content) else {
                say("no table")
                exit(1)
            }
            say("columns " + table.tableColumns.map(\.title).joined(separator: ","))
            say("rows \(table.numberOfRows)")
            for (column, ascending) in [(1, true), (1, false), (0, true)] {
                // the column's own descriptor, as a header click uses it (Apple's is a subclass of NSSortDescriptor)
                if let prototype = table.tableColumns[column].sortDescriptorPrototype,
                   let sort = ascending ? prototype : prototype.reversedSortDescriptor as? NSSortDescriptor {
                    table.sortDescriptors = [sort]
                } else {
                    say("column \(column) does not sort")
                }
                try? await Task.sleep(for: .seconds(2))
            }
            UserDefaults.standard.removeObject(forKey: "tableColumns")
            exit(0)
        }
    }
}

@main
struct Program: App {
    init() {
        NSApplication.shared.setActivationPolicy(.regular)
    }

    var body: some Scene {
        WindowGroup("Table") { Primary() }
    }
}
