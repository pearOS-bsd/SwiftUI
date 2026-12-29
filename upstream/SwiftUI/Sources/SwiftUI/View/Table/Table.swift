//
//  Table.swift
//  SwiftUI
//
//  pearOS (BSD-2-Clause). Table and TableColumn on NSTableView.
//
//  Gaps: only Table(data:columns:) with and without selection; no sorting, no
//  TableRow / rows builder, no column customization or outline rows; up to ten
//  columns. The column protocol has its own requirement, not Apple's
//  _makeContent, so it is source compatible only.

#if os(macOS)
import AppKit
public import Foundation
public import SwiftUICore

// MARK: - Column content

/// One column, type-erased.
public struct _TableColumnDescription<RowValue> {
    var title: Text
    var minWidth: CGFloat?
    var idealWidth: CGFloat?
    var maxWidth: CGFloat?
    var cell: (RowValue) -> AnyView
}

@available(SwiftUI_v3_0, *)
@MainActor
@preconcurrency
public protocol TableColumnContent<TableRowValue, TableColumnSortComparator> {
    associatedtype TableRowValue: Identifiable
    associatedtype TableColumnSortComparator: SortComparator
    var _columns: [_TableColumnDescription<TableRowValue>] { get }
}

@available(SwiftUI_v3_0, *)
public struct TableColumn<RowValue, Sort, Content, Label>: TableColumnContent
    where RowValue: Identifiable, Sort: SortComparator, Content: View, Label: View {
    public typealias TableRowValue = RowValue
    public typealias TableColumnSortComparator = Sort

    var title: Text
    nonisolated(unsafe) var content: (RowValue) -> Content
    var minWidth: CGFloat?
    var idealWidth: CGFloat?
    var maxWidth: CGFloat?

    public var _columns: [_TableColumnDescription<RowValue>] {
        let content = content
        return [.init(
            title: title, minWidth: minWidth, idealWidth: idealWidth, maxWidth: maxWidth,
            cell: { AnyView(content($0)) }
        )]
    }

    nonisolated public func width(_ width: CGFloat? = nil) -> TableColumn<RowValue, Sort, Content, Label> {
        self.width(min: width, ideal: width, max: width)
    }

    nonisolated public func width(
        min: CGFloat? = nil,
        ideal: CGFloat? = nil,
        max: CGFloat? = nil
    ) -> TableColumn<RowValue, Sort, Content, Label> {
        var copy = self
        copy.minWidth = min
        copy.idealWidth = ideal
        copy.maxWidth = max
        return copy
    }
}

@available(SwiftUI_v3_0, *)
extension TableColumn where Sort == Never, Label == Text {
    nonisolated public init(_ text: Text, @ViewBuilder content: @escaping (RowValue) -> Content) {
        title = text
        self.content = content
    }

    nonisolated public init(_ titleKey: LocalizedStringKey, @ViewBuilder content: @escaping (RowValue) -> Content) {
        self.init(Text(titleKey), content: content)
    }

    @_disfavoredOverload
    nonisolated public init<S>(_ title: S, @ViewBuilder content: @escaping (RowValue) -> Content) where S: StringProtocol {
        self.init(Text(title), content: content)
    }

    nonisolated public init(_ text: Text, value: KeyPath<RowValue, String>) where Content == Text {
        self.init(text) { Text($0[keyPath: value]) }
    }

    nonisolated public init(_ titleKey: LocalizedStringKey, value: KeyPath<RowValue, String>) where Content == Text {
        self.init(Text(titleKey), value: value)
    }

    @_disfavoredOverload
    nonisolated public init<S>(_ title: S, value: KeyPath<RowValue, String>) where Content == Text, S: StringProtocol {
        self.init(Text(title), value: value)
    }
}

@available(SwiftUI_v3_0, *)
@frozen
public struct TupleTableColumnContent<RowValue, Sort, T>: TableColumnContent
    where RowValue: Identifiable, Sort: SortComparator {
    public typealias TableRowValue = RowValue
    public typealias TableColumnSortComparator = Sort

    public var value: T
    public var _columns: [_TableColumnDescription<RowValue>]
}

@available(SwiftUI_v3_0, *)
@resultBuilder
@MainActor
public struct TableColumnBuilder<RowValue, Sort> where RowValue: Identifiable, Sort: SortComparator {
    public static func buildExpression<Content, Label>(
        _ column: TableColumn<RowValue, Sort, Content, Label>
    ) -> TableColumn<RowValue, Sort, Content, Label> {
        column
    }

    public static func buildBlock<Column>(_ column: Column) -> Column
        where Column: TableColumnContent, Column.TableRowValue == RowValue {
        column
    }

    public static func buildBlock<C0, C1>(
        _ c0: C0, _ c1: C1
    ) -> TupleTableColumnContent<RowValue, Sort, (C0, C1)>
        where C0: TableColumnContent, C0.TableRowValue == RowValue,
            C1: TableColumnContent, C1.TableRowValue == RowValue {
        var columns: [_TableColumnDescription<RowValue>] = []
        columns += c0._columns
        columns += c1._columns
        return TupleTableColumnContent(value: (c0, c1), _columns: columns)
    }

    public static func buildBlock<C0, C1, C2>(
        _ c0: C0, _ c1: C1, _ c2: C2
    ) -> TupleTableColumnContent<RowValue, Sort, (C0, C1, C2)>
        where C0: TableColumnContent, C0.TableRowValue == RowValue,
            C1: TableColumnContent, C1.TableRowValue == RowValue,
            C2: TableColumnContent, C2.TableRowValue == RowValue {
        var columns: [_TableColumnDescription<RowValue>] = []
        columns += c0._columns
        columns += c1._columns
        columns += c2._columns
        return TupleTableColumnContent(value: (c0, c1, c2), _columns: columns)
    }

    public static func buildBlock<C0, C1, C2, C3>(
        _ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3
    ) -> TupleTableColumnContent<RowValue, Sort, (C0, C1, C2, C3)>
        where C0: TableColumnContent, C0.TableRowValue == RowValue,
            C1: TableColumnContent, C1.TableRowValue == RowValue,
            C2: TableColumnContent, C2.TableRowValue == RowValue,
            C3: TableColumnContent, C3.TableRowValue == RowValue {
        var columns: [_TableColumnDescription<RowValue>] = []
        columns += c0._columns
        columns += c1._columns
        columns += c2._columns
        columns += c3._columns
        return TupleTableColumnContent(value: (c0, c1, c2, c3), _columns: columns)
    }

    public static func buildBlock<C0, C1, C2, C3, C4>(
        _ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4
    ) -> TupleTableColumnContent<RowValue, Sort, (C0, C1, C2, C3, C4)>
        where C0: TableColumnContent, C0.TableRowValue == RowValue,
            C1: TableColumnContent, C1.TableRowValue == RowValue,
            C2: TableColumnContent, C2.TableRowValue == RowValue,
            C3: TableColumnContent, C3.TableRowValue == RowValue,
            C4: TableColumnContent, C4.TableRowValue == RowValue {
        var columns: [_TableColumnDescription<RowValue>] = []
        columns += c0._columns
        columns += c1._columns
        columns += c2._columns
        columns += c3._columns
        columns += c4._columns
        return TupleTableColumnContent(value: (c0, c1, c2, c3, c4), _columns: columns)
    }

    public static func buildBlock<C0, C1, C2, C3, C4, C5>(
        _ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5
    ) -> TupleTableColumnContent<RowValue, Sort, (C0, C1, C2, C3, C4, C5)>
        where C0: TableColumnContent, C0.TableRowValue == RowValue,
            C1: TableColumnContent, C1.TableRowValue == RowValue,
            C2: TableColumnContent, C2.TableRowValue == RowValue,
            C3: TableColumnContent, C3.TableRowValue == RowValue,
            C4: TableColumnContent, C4.TableRowValue == RowValue,
            C5: TableColumnContent, C5.TableRowValue == RowValue {
        var columns: [_TableColumnDescription<RowValue>] = []
        columns += c0._columns
        columns += c1._columns
        columns += c2._columns
        columns += c3._columns
        columns += c4._columns
        columns += c5._columns
        return TupleTableColumnContent(value: (c0, c1, c2, c3, c4, c5), _columns: columns)
    }

    public static func buildBlock<C0, C1, C2, C3, C4, C5, C6>(
        _ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6
    ) -> TupleTableColumnContent<RowValue, Sort, (C0, C1, C2, C3, C4, C5, C6)>
        where C0: TableColumnContent, C0.TableRowValue == RowValue,
            C1: TableColumnContent, C1.TableRowValue == RowValue,
            C2: TableColumnContent, C2.TableRowValue == RowValue,
            C3: TableColumnContent, C3.TableRowValue == RowValue,
            C4: TableColumnContent, C4.TableRowValue == RowValue,
            C5: TableColumnContent, C5.TableRowValue == RowValue,
            C6: TableColumnContent, C6.TableRowValue == RowValue {
        var columns: [_TableColumnDescription<RowValue>] = []
        columns += c0._columns
        columns += c1._columns
        columns += c2._columns
        columns += c3._columns
        columns += c4._columns
        columns += c5._columns
        columns += c6._columns
        return TupleTableColumnContent(value: (c0, c1, c2, c3, c4, c5, c6), _columns: columns)
    }

    public static func buildBlock<C0, C1, C2, C3, C4, C5, C6, C7>(
        _ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6, _ c7: C7
    ) -> TupleTableColumnContent<RowValue, Sort, (C0, C1, C2, C3, C4, C5, C6, C7)>
        where C0: TableColumnContent, C0.TableRowValue == RowValue,
            C1: TableColumnContent, C1.TableRowValue == RowValue,
            C2: TableColumnContent, C2.TableRowValue == RowValue,
            C3: TableColumnContent, C3.TableRowValue == RowValue,
            C4: TableColumnContent, C4.TableRowValue == RowValue,
            C5: TableColumnContent, C5.TableRowValue == RowValue,
            C6: TableColumnContent, C6.TableRowValue == RowValue,
            C7: TableColumnContent, C7.TableRowValue == RowValue {
        var columns: [_TableColumnDescription<RowValue>] = []
        columns += c0._columns
        columns += c1._columns
        columns += c2._columns
        columns += c3._columns
        columns += c4._columns
        columns += c5._columns
        columns += c6._columns
        columns += c7._columns
        return TupleTableColumnContent(value: (c0, c1, c2, c3, c4, c5, c6, c7), _columns: columns)
    }

    public static func buildBlock<C0, C1, C2, C3, C4, C5, C6, C7, C8>(
        _ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6, _ c7: C7, _ c8: C8
    ) -> TupleTableColumnContent<RowValue, Sort, (C0, C1, C2, C3, C4, C5, C6, C7, C8)>
        where C0: TableColumnContent, C0.TableRowValue == RowValue,
            C1: TableColumnContent, C1.TableRowValue == RowValue,
            C2: TableColumnContent, C2.TableRowValue == RowValue,
            C3: TableColumnContent, C3.TableRowValue == RowValue,
            C4: TableColumnContent, C4.TableRowValue == RowValue,
            C5: TableColumnContent, C5.TableRowValue == RowValue,
            C6: TableColumnContent, C6.TableRowValue == RowValue,
            C7: TableColumnContent, C7.TableRowValue == RowValue,
            C8: TableColumnContent, C8.TableRowValue == RowValue {
        var columns: [_TableColumnDescription<RowValue>] = []
        columns += c0._columns
        columns += c1._columns
        columns += c2._columns
        columns += c3._columns
        columns += c4._columns
        columns += c5._columns
        columns += c6._columns
        columns += c7._columns
        columns += c8._columns
        return TupleTableColumnContent(value: (c0, c1, c2, c3, c4, c5, c6, c7, c8), _columns: columns)
    }

    public static func buildBlock<C0, C1, C2, C3, C4, C5, C6, C7, C8, C9>(
        _ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6, _ c7: C7, _ c8: C8, _ c9: C9
    ) -> TupleTableColumnContent<RowValue, Sort, (C0, C1, C2, C3, C4, C5, C6, C7, C8, C9)>
        where C0: TableColumnContent, C0.TableRowValue == RowValue,
            C1: TableColumnContent, C1.TableRowValue == RowValue,
            C2: TableColumnContent, C2.TableRowValue == RowValue,
            C3: TableColumnContent, C3.TableRowValue == RowValue,
            C4: TableColumnContent, C4.TableRowValue == RowValue,
            C5: TableColumnContent, C5.TableRowValue == RowValue,
            C6: TableColumnContent, C6.TableRowValue == RowValue,
            C7: TableColumnContent, C7.TableRowValue == RowValue,
            C8: TableColumnContent, C8.TableRowValue == RowValue,
            C9: TableColumnContent, C9.TableRowValue == RowValue {
        var columns: [_TableColumnDescription<RowValue>] = []
        columns += c0._columns
        columns += c1._columns
        columns += c2._columns
        columns += c3._columns
        columns += c4._columns
        columns += c5._columns
        columns += c6._columns
        columns += c7._columns
        columns += c8._columns
        columns += c9._columns
        return TupleTableColumnContent(value: (c0, c1, c2, c3, c4, c5, c6, c7, c8, c9), _columns: columns)
    }
}

// MARK: - Row content

@available(SwiftUI_v3_0, *)
public protocol TableRowContent<TableRowValue> {
    associatedtype TableRowValue: Identifiable
    var _rows: [TableRowValue] { get }
}

@available(SwiftUI_v3_0, *)
public struct TableForEachContent<Data>: TableRowContent
    where Data: RandomAccessCollection, Data.Element: Identifiable {
    public typealias TableRowValue = Data.Element

    var data: Data

    public var _rows: [Data.Element] { Array(data) }
}

// MARK: - Table

/// A container that presents rows of data in one or more columns.
@available(SwiftUI_v3_0, *)
public struct Table<Value, Rows, Columns>: View
    where Value == Rows.TableRowValue, Rows: TableRowContent, Columns: TableColumnContent,
    Rows.TableRowValue == Columns.TableRowValue {
    var rows: Rows
    var columns: Columns
    var selected: (() -> Set<Value.ID>)?
    var select: ((Set<Value.ID>) -> Void)?
    var allowsMultipleSelection = false

    public init<Data>(_ data: Data, @TableColumnBuilder<Value, Never> columns: () -> Columns)
        where Rows == TableForEachContent<Data>, Data: RandomAccessCollection, Columns.TableRowValue == Data.Element {
        rows = TableForEachContent(data: data)
        self.columns = columns()
    }

    public init<Data>(
        _ data: Data,
        selection: Binding<Value.ID?>,
        @TableColumnBuilder<Value, Never> columns: () -> Columns
    ) where Rows == TableForEachContent<Data>, Data: RandomAccessCollection, Columns.TableRowValue == Data.Element {
        self.init(data, columns: columns)
        selected = { selection.wrappedValue.map { [$0] } ?? [] }
        select = { selection.wrappedValue = $0.first }
    }

    public init<Data>(
        _ data: Data,
        selection: Binding<Set<Value.ID>>,
        @TableColumnBuilder<Value, Never> columns: () -> Columns
    ) where Rows == TableForEachContent<Data>, Data: RandomAccessCollection, Columns.TableRowValue == Data.Element {
        self.init(data, columns: columns)
        selected = { selection.wrappedValue }
        select = { selection.wrappedValue = $0 }
        allowsMultipleSelection = true
    }

    public var body: some View {
        PlatformTableView<Value>(
            rows: rows._rows,
            columns: columns._columns,
            selection: selected?() ?? [],
            select: select,
            allowsMultipleSelection: allowsMultipleSelection
        )
    }
}

// MARK: - PlatformTableView

private struct PlatformTableView<Value>: NSViewRepresentable where Value: Identifiable {
    var rows: [Value]
    var columns: [_TableColumnDescription<Value>]
    var selection: Set<Value.ID>
    var select: ((Set<Value.ID>) -> Void)?
    var allowsMultipleSelection: Bool

    final class Coordinator: NSObject, NSTableViewDataSource, NSTableViewDelegate {
        var parent: PlatformTableView?
        var environment = EnvironmentValues()
        var updating = false

        func numberOfRows(in tableView: NSTableView) -> Int {
            parent?.rows.count ?? 0
        }

        func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
            guard let parent, let tableColumn,
                  let index = tableView.tableColumns.firstIndex(of: tableColumn),
                  parent.columns.indices.contains(index), parent.rows.indices.contains(row)
            else { return nil }
            let root = AnyView(
                parent.columns[index].cell(parent.rows[row])
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                    .environment(\.self, environment)
            )
            return NSHostingView(rootView: root)
        }

        func tableViewSelectionDidChange(_ notification: Notification) {
            guard !updating, let parent, let table = notification.object as? NSTableView else { return }
            let ids = table.selectedRowIndexes.compactMap {
                parent.rows.indices.contains($0) ? parent.rows[$0].id : nil
            }
            parent.select?(Set(ids))
        }

        func selectionShouldChange(in tableView: NSTableView) -> Bool {
            parent?.select != nil
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> NSScrollView {
        let table = NSTableView()
        table.style = .inset
        table.usesAlternatingRowBackgroundColors = true
        table.columnAutoresizingStyle = .uniformColumnAutoresizingStyle
        table.dataSource = context.coordinator
        table.delegate = context.coordinator
        let scroll = NSScrollView()
        scroll.documentView = table
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        guard let table = scroll.documentView as? NSTableView else { return }
        let coordinator = context.coordinator
        coordinator.parent = self
        coordinator.environment = context.environment
        coordinator.updating = true
        defer { coordinator.updating = false }

        table.allowsMultipleSelection = allowsMultipleSelection
        if table.numberOfColumns != columns.count {
            table.tableColumns.forEach(table.removeTableColumn)
            for (i, column) in columns.enumerated() {
                let tableColumn = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("\(i)"))
                if let min = column.minWidth { tableColumn.minWidth = min }
                if let max = column.maxWidth { tableColumn.maxWidth = max }
                if let ideal = column.idealWidth { tableColumn.width = ideal }
                table.addTableColumn(tableColumn)
            }
            table.sizeToFit()
        }
        for (column, tableColumn) in zip(columns, table.tableColumns) {
            tableColumn.title = column.title._resolveText(in: context.environment)
        }
        table.reloadData()
        let indexes = IndexSet(rows.indices.filter { selection.contains(rows[$0].id) })
        table.selectRowIndexes(indexes, byExtendingSelection: false)
    }
}
#endif
