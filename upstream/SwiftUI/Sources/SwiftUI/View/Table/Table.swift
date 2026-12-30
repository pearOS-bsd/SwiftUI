//
//  Table.swift
//  SwiftUI
//
//  pearOS (BSD-2-Clause). Table and TableColumn on NSTableView.
//
//  Gaps: no TableRow / rows builder and no outline rows; up to ten columns; a
//  column customization holds order, hidden columns and widths, in our own
//  encoding (Apple's stored form was not examined). The column protocol has its own requirement, not Apple's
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
    /// The column's `SortComparator`, if a click on its header sorts.
    var comparator: Any? = nil
    var customizationID: String? = nil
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
    nonisolated(unsafe) var comparator: Sort? = nil

    public var _columns: [_TableColumnDescription<RowValue>] {
        let content = content
        return [.init(
            title: title, minWidth: minWidth, idealWidth: idealWidth, maxWidth: maxWidth,
            cell: { AnyView(content($0)) }, comparator: comparator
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

// MARK: - Sortable columns

@available(SwiftUI_v3_0, *)
extension TableColumn where Sort == KeyPathComparator<RowValue>, Label == Text {
    nonisolated public init<V>(
        _ titleKey: LocalizedStringKey,
        value: KeyPath<RowValue, V>,
        @ViewBuilder content: @escaping (RowValue) -> Content
    ) where V: Comparable {
        title = Text(titleKey)
        self.content = content
        comparator = KeyPathComparator(value)
    }

    @_disfavoredOverload
    nonisolated public init<S, V>(
        _ title: S,
        value: KeyPath<RowValue, V>,
        @ViewBuilder content: @escaping (RowValue) -> Content
    ) where S: StringProtocol, V: Comparable {
        self.title = Text(title)
        self.content = content
        comparator = KeyPathComparator(value)
    }

    nonisolated public init<V, C>(
        _ titleKey: LocalizedStringKey,
        value: KeyPath<RowValue, V>,
        comparator: C,
        @ViewBuilder content: @escaping (RowValue) -> Content
    ) where V == C.Compared, C: SortComparator {
        title = Text(titleKey)
        self.content = content
        self.comparator = KeyPathComparator(value, comparator: comparator)
    }

    nonisolated public init(
        _ titleKey: LocalizedStringKey,
        value: KeyPath<RowValue, String>,
        comparator: String.StandardComparator = .localizedStandard
    ) where Content == Text {
        title = Text(titleKey)
        content = { Text($0[keyPath: value]) }
        self.comparator = KeyPathComparator(value, comparator: comparator)
    }

    @_disfavoredOverload
    nonisolated public init<S>(
        _ title: S,
        value: KeyPath<RowValue, String>,
        comparator: String.StandardComparator = .localizedStandard
    ) where Content == Text, S: StringProtocol {
        self.title = Text(title)
        self.content = { Text($0[keyPath: value]) }
        self.comparator = KeyPathComparator(value, comparator: comparator)
    }
}

// MARK: - Column customization

/// The order, visibility and widths the user gave the columns of a table.
@available(SwiftUI_v5_0, *)
public struct TableColumnCustomization<RowValue>: Equatable, Codable, Sendable where RowValue: Identifiable {
    var order: [String] = []
    var hidden: Set<String> = []
    var widths: [String: CGFloat] = [:]

    public init() {}
}

private struct _IdentifiedColumns<Base>: TableColumnContent where Base: TableColumnContent {
    typealias TableRowValue = Base.TableRowValue
    typealias TableColumnSortComparator = Base.TableColumnSortComparator

    var base: Base
    var id: String

    var _columns: [_TableColumnDescription<Base.TableRowValue>] {
        base._columns.map {
            var column = $0
            column.customizationID = id
            return column
        }
    }
}

@available(SwiftUI_v5_0, *)
extension TableColumnContent {
    nonisolated public func customizationID(
        _ id: String
    ) -> some TableColumnContent<TableRowValue, TableColumnSortComparator> {
        MainActor.assumeIsolated { _IdentifiedColumns(base: self, id: id) }
    }
}

// MARK: - TableStyle

/// Ours draws every table with `NSTableView`; a style chooses its border and row backgrounds.
@available(SwiftUI_v3_0, *)
public protocol TableStyle {}

protocol _TableStyleOptions {
    var options: TableStyleOptions { get }
}

struct TableStyleOptions: Equatable {
    var bordered = false
    var alternates = true
}

@available(SwiftUI_v3_0, *)
public struct InsetTableStyle: TableStyle, _TableStyleOptions {
    var alternates = true

    public init() {}

    public init(alternatesRowBackgrounds: Bool) {
        alternates = alternatesRowBackgrounds
    }

    var options: TableStyleOptions { .init(bordered: false, alternates: alternates) }
}

@available(SwiftUI_v3_0, *)
public struct BorderedTableStyle: TableStyle, _TableStyleOptions {
    var alternates = true

    public init() {}

    public init(alternatesRowBackgrounds: Bool) {
        alternates = alternatesRowBackgrounds
    }

    var options: TableStyleOptions { .init(bordered: true, alternates: alternates) }
}

private struct TableStyleKey: EnvironmentKey {
    static var defaultValue: TableStyleOptions { .init() }
}

extension EnvironmentValues {
    var tableStyleOptions: TableStyleOptions {
        get { self[TableStyleKey.self] }
        set { self[TableStyleKey.self] = newValue }
    }
}

@available(SwiftUI_v3_0, *)
extension View {
    nonisolated public func tableStyle<S>(_ style: S) -> some View where S: TableStyle {
        environment(\.tableStyleOptions, (style as? any _TableStyleOptions)?.options ?? .init())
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
    /// The column and direction the rows are sorted by, and the call for a header click.
    var sorted: (([_TableColumnDescription<Value>]) -> (Int, Bool)?)?
    var sort: ((_TableColumnDescription<Value>, Bool) -> Void)?
    var customization: Binding<TableColumnCustomization<Value>>?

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

    public init<Data, Sort>(
        _ data: Data,
        selection: Binding<Set<Value.ID>>,
        sortOrder: Binding<[Sort]>,
        @TableColumnBuilder<Value, Sort> columns: () -> Columns
    ) where Rows == TableForEachContent<Data>, Data: RandomAccessCollection, Sort: SortComparator,
        Columns.TableRowValue == Data.Element, Data.Element == Sort.Compared {
        rows = TableForEachContent(data: data)
        self.columns = columns()
        selected = { selection.wrappedValue }
        select = { selection.wrappedValue = $0 }
        allowsMultipleSelection = true
        sorted = { columns in
            guard let first = sortOrder.wrappedValue.first else { return nil }
            for (index, column) in columns.enumerated() {
                guard var comparator = column.comparator as? Sort else { continue }
                comparator.order = first.order
                if comparator == first { return (index, first.order == .forward) }
            }
            return nil
        }
        sort = { column, ascending in
            guard var comparator = column.comparator as? Sort else { return }
            comparator.order = ascending ? .forward : .reverse
            // the clicked column sorts first, the earlier ones break its ties
            sortOrder.wrappedValue = [comparator] + sortOrder.wrappedValue.filter {
                var other = $0
                other.order = comparator.order
                return other != comparator
            }
        }
    }

    @available(SwiftUI_v5_0, *)
    public init<Data, Sort>(
        _ data: Data,
        selection: Binding<Set<Value.ID>>,
        sortOrder: Binding<[Sort]>,
        columnCustomization: Binding<TableColumnCustomization<Value>>,
        @TableColumnBuilder<Value, Sort> columns: () -> Columns
    ) where Rows == TableForEachContent<Data>, Data: RandomAccessCollection, Sort: SortComparator,
        Columns.TableRowValue == Data.Element, Data.Element == Sort.Compared {
        self.init(data, selection: selection, sortOrder: sortOrder, columns: columns)
        customization = columnCustomization
    }

    public var body: some View {
        PlatformTableView<Value>(
            rows: rows._rows,
            columns: columns._columns,
            selection: selected?() ?? [],
            select: select,
            allowsMultipleSelection: allowsMultipleSelection,
            sorted: sorted?(columns._columns),
            sort: sort,
            customization: customization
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
    var sorted: (Int, Bool)?
    var sort: ((_TableColumnDescription<Value>, Bool) -> Void)?
    var customization: Binding<TableColumnCustomization<Value>>?

    static func columnID(_ column: _TableColumnDescription<Value>, at index: Int) -> String {
        column.customizationID ?? "\(index)"
    }

    final class Coordinator: NSObject, NSTableViewDataSource, NSTableViewDelegate {
        var parent: PlatformTableView?
        var environment = EnvironmentValues()
        var updating = false

        func numberOfRows(in tableView: NSTableView) -> Int {
            parent?.rows.count ?? 0
        }

        func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
            guard let parent, let tableColumn,
                  let index = column(of: tableColumn),
                  parent.columns.indices.contains(index), parent.rows.indices.contains(row)
            else { return nil }
            let root = AnyView(
                parent.columns[index].cell(parent.rows[row])
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                    .environment(\.self, environment)
            )
            return NSHostingView(rootView: root)
        }

        func column(of tableColumn: NSTableColumn) -> Int? {
            guard let parent else { return nil }
            return parent.columns.indices.first {
                PlatformTableView.columnID(parent.columns[$0], at: $0) == tableColumn.identifier.rawValue
            }
        }

        func tableView(_ tableView: NSTableView, sortDescriptorsDidChange oldDescriptors: [NSSortDescriptor]) {
            guard !updating, let parent, let first = tableView.sortDescriptors.first,
                  let index = first.key.flatMap(Int.init), parent.columns.indices.contains(index)
            else { return }
            parent.sort?(parent.columns[index], first.ascending)
        }

        func tableViewColumnDidMove(_ notification: Notification) {
            remember(notification.object)
        }

        func tableViewColumnDidResize(_ notification: Notification) {
            remember(notification.object)
        }

        /// Writes the order and widths the user chose into the customization.
        private func remember(_ object: Any?) {
            guard !updating, let binding = parent?.customization, let table = object as? NSTableView else { return }
            var value = binding.wrappedValue
            value.order = table.tableColumns.map(\.identifier.rawValue)
            for column in table.tableColumns { value.widths[column.identifier.rawValue] = column.width }
            if value != binding.wrappedValue { binding.wrappedValue = value }
        }

        @objc func toggleColumn(_ item: NSMenuItem) {
            guard let binding = parent?.customization, let id = item.representedObject as? String else { return }
            var value = binding.wrappedValue
            if value.hidden.remove(id) == nil { value.hidden.insert(id) }
            binding.wrappedValue = value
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
        let style = context.environment.tableStyleOptions
        table.usesAlternatingRowBackgroundColors = style.alternates
        scroll.borderType = style.bordered ? .bezelBorder : .noBorder

        let ids = columns.indices.map { Self.columnID(columns[$0], at: $0) }
        if Set(table.tableColumns.map(\.identifier.rawValue)) != Set(ids) {
            table.tableColumns.forEach(table.removeTableColumn)
            for (i, column) in columns.enumerated() {
                let tableColumn = NSTableColumn(identifier: NSUserInterfaceItemIdentifier(ids[i]))
                if let min = column.minWidth { tableColumn.minWidth = min }
                if let max = column.maxWidth { tableColumn.maxWidth = max }
                if let ideal = column.idealWidth { tableColumn.width = ideal }
                if column.comparator != nil {
                    tableColumn.sortDescriptorPrototype = NSSortDescriptor(key: "\(i)", ascending: true)
                }
                table.addTableColumn(tableColumn)
            }
            table.sizeToFit()
        }
        for (i, column) in columns.enumerated() {
            table.tableColumn(withIdentifier: NSUserInterfaceItemIdentifier(ids[i]))?.title =
                column.title._resolveText(in: context.environment)
        }
        applyCustomization(to: table, ids: ids, coordinator: coordinator)
        table.sortDescriptors = sorted.map { [NSSortDescriptor(key: "\($0.0)", ascending: $0.1)] } ?? []
        table.reloadData()
        let indexes = IndexSet(rows.indices.filter { selection.contains(rows[$0].id) })
        table.selectRowIndexes(indexes, byExtendingSelection: false)
    }

    private func applyCustomization(to table: NSTableView, ids: [String], coordinator: Coordinator) {
        table.allowsColumnReordering = customization != nil
        guard let value = customization?.wrappedValue else {
            table.headerView?.menu = nil
            return
        }
        var position = 0
        for id in value.order {
            let index = table.column(withIdentifier: NSUserInterfaceItemIdentifier(id))
            guard index >= 0 else { continue }
            if index != position { table.moveColumn(index, toColumn: position) }
            position += 1
        }
        let menu = NSMenu()
        for tableColumn in table.tableColumns {
            let id = tableColumn.identifier.rawValue
            tableColumn.isHidden = value.hidden.contains(id)
            if let width = value.widths[id] { tableColumn.width = width }
            let item = NSMenuItem(title: tableColumn.title, action: #selector(Coordinator.toggleColumn(_:)), keyEquivalent: "")
            item.target = coordinator
            item.representedObject = id
            item.state = tableColumn.isHidden ? .off : .on
            menu.addItem(item)
        }
        table.headerView?.menu = menu
    }
}
#endif
