//
//  TableRows.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).  The rows of a table: TableRow, the row builder, sections, ForEach and the
//  row modifiers.  A table shows the values of its rows in order.  Section headers are not drawn yet, and the row
//  modifiers (item provider, drop, hover) link and do nothing.

#if os(macOS)
public import Foundation
@_spi(ForSwiftUIOnly)
public import SwiftUICore
public import UniformTypeIdentifiers

// MARK: - TableRowContent

@available(SwiftUI_v3_0, *)
public struct _TableRowInputs {}

@available(SwiftUI_v3_0, *)
public struct _TableRowOutputs {}

@available(SwiftUI_v3_0, *)
@MainActor
@preconcurrency
public protocol TableRowContent<TableRowValue> {
    associatedtype TableRowValue: Identifiable = Self.TableRowBody.TableRowValue
    associatedtype TableRowBody: TableRowContent
    @MainActor @preconcurrency var tableRowBody: Self.TableRowBody { get }
    nonisolated static func _makeRows(content: _GraphValue<Self>, inputs: _TableRowInputs) -> _TableRowOutputs
    nonisolated static func _tableRowCount(inputs: _TableRowInputs) -> Int?
    nonisolated static func _containsOutlineSymbol(inputs: _TableRowInputs) -> Bool
}

@available(SwiftUI_v3_0, *)
extension TableRowContent {
    nonisolated public static func _makeRows(content: _GraphValue<Self>, inputs: _TableRowInputs) -> _TableRowOutputs {
        _TableRowOutputs()
    }

    nonisolated public static func _tableRowCount(inputs: _TableRowInputs) -> Int? {
        nil
    }

    nonisolated public static func _containsOutlineSymbol(inputs: _TableRowInputs) -> Bool {
        false
    }

    /// The values of the rows, in order.
    var _rows: [TableRowValue] {
        var values: [Any] = []
        collectRows(self, into: &values)
        return values.compactMap { $0 as? TableRowValue }
    }
}

/// Row content that knows its values without a body.
@MainActor
protocol PrimitiveTableRows {
    func appendRows(to values: inout [Any])
}

@MainActor
private func collectRows<Content: TableRowContent>(_ content: Content, into values: inout [Any]) {
    if let primitive = content as? any PrimitiveTableRows {
        primitive.appendRows(to: &values)
    } else if Content.TableRowBody.self != Never.self {
        collectRows(content.tableRowBody, into: &values)
    }
}

@MainActor
private func collectAny(_ content: Any, into values: inout [Any]) {
    if let content = content as? any TableRowContent {
        collectRows(content, into: &values)
    }
}

@available(SwiftUI_v3_0, *)
extension Never: TableRowContent {
    public typealias TableRowValue = Never
    public typealias TableRowBody = Never
    public var tableRowBody: Never { fatalError("Never has no rows") }
}

@available(SwiftUI_v3_0, *)
public struct TableRow<Value>: TableRowContent, PrimitiveTableRows where Value: Identifiable {
    public typealias TableRowValue = Value
    public typealias TableRowBody = Never

    var value: Value

    public init(_ value: Value) {
        self.value = value
    }

    public var tableRowBody: Never { fatalError("TableRow has no body") }

    func appendRows(to values: inout [Any]) {
        values.append(value)
    }
}

@available(*, unavailable)
extension TableRow: Sendable {}

@available(SwiftUI_v3_0, *)
public struct TableForEachContent<Data>: TableRowContent, PrimitiveTableRows
where Data: RandomAccessCollection, Data.Element: Identifiable {
    public typealias TableRowValue = Data.Element
    public typealias TableRowBody = Never

    var data: Data

    public var tableRowBody: Never { fatalError("TableForEachContent has no body") }

    func appendRows(to values: inout [Any]) {
        for element in data {
            values.append(element)
        }
    }
}

@available(SwiftUI_v3_0, *)
@frozen
public struct TupleTableRowContent<Value, T>: TableRowContent where Value: Identifiable {
    public typealias TableRowValue = Value
    public typealias TableRowBody = Never

    public var value: T

    @usableFromInline
    init(_ value: T, ofType: Value.Type) {
        self.value = value
    }

    public var tableRowBody: Never { fatalError("TupleTableRowContent has no body") }
}

extension TupleTableRowContent: PrimitiveTableRows {
    func appendRows(to values: inout [Any]) {
        for child in Mirror(reflecting: value).children {
            collectAny(child.value, into: &values)
        }
    }
}

@available(SwiftUI_v3_0, *)
public struct EmptyTableRowContent<Value>: TableRowContent, PrimitiveTableRows where Value: Identifiable {
    public typealias TableRowValue = Value
    public typealias TableRowBody = Never

    public var tableRowBody: Never { fatalError("EmptyTableRowContent has no body") }

    func appendRows(to values: inout [Any]) {}
}

@available(SwiftUI_v3_0, *)
public struct TableHeaderRowContent<Value, Content>: TableRowContent, PrimitiveTableRows
where Value: Identifiable, Content: View {
    public typealias TableRowValue = Value
    public typealias TableRowBody = Never

    var header: Content

    public var tableRowBody: Never { fatalError("TableHeaderRowContent has no body") }

    func appendRows(to values: inout [Any]) {}
}

@available(SwiftUI_v3_0, *)
@resultBuilder
public struct TableRowBuilder<Value> where Value: Identifiable {
    public static func buildExpression<Content>(_ content: Content) -> Content
    where Value == Content.TableRowValue, Content: TableRowContent {
        content
    }

    public static func buildBlock<C>(_ content: C) -> C where Value == C.TableRowValue, C: TableRowContent {
        content
    }

    public static func buildBlock<C0, C1>(_ c0: C0, _ c1: C1) -> TupleTableRowContent<Value, (C0, C1)>
    where Value == C0.TableRowValue, C0: TableRowContent, C1: TableRowContent, C0.TableRowValue == C1.TableRowValue {
        TupleTableRowContent((c0, c1), ofType: Value.self)
    }

    public static func buildBlock<C0, C1, C2>(_ c0: C0, _ c1: C1, _ c2: C2) -> TupleTableRowContent<Value, (C0, C1, C2)>
    where Value == C0.TableRowValue, C0: TableRowContent, C1: TableRowContent, C2: TableRowContent,
          C0.TableRowValue == C1.TableRowValue, C1.TableRowValue == C2.TableRowValue {
        TupleTableRowContent((c0, c1, c2), ofType: Value.self)
    }

    public static func buildBlock<C0, C1, C2, C3>(
        _ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3
    ) -> TupleTableRowContent<Value, (C0, C1, C2, C3)>
    where Value == C0.TableRowValue, C0: TableRowContent, C1: TableRowContent, C2: TableRowContent, C3: TableRowContent,
          C0.TableRowValue == C1.TableRowValue, C1.TableRowValue == C2.TableRowValue,
          C2.TableRowValue == C3.TableRowValue {
        TupleTableRowContent((c0, c1, c2, c3), ofType: Value.self)
    }

    public static func buildIf<C>(_ content: C?) -> C? where Value == C.TableRowValue, C: TableRowContent {
        content
    }

    public static func buildEither<T, F>(first: T) -> _ConditionalContent<T, F>
    where Value == T.TableRowValue, T: TableRowContent, F: TableRowContent, T.TableRowValue == F.TableRowValue {
        _ConditionalContent(rowStorage: .trueContent(first))
    }

    public static func buildEither<T, F>(second: F) -> _ConditionalContent<T, F>
    where Value == T.TableRowValue, T: TableRowContent, F: TableRowContent, T.TableRowValue == F.TableRowValue {
        _ConditionalContent(rowStorage: .falseContent(second))
    }
}

@available(*, unavailable)
extension TableRowBuilder: Sendable {}

// MARK: - Standard containers as row content

@available(SwiftUI_v3_0, *)
extension _ConditionalContent: TableRowContent where TrueContent: TableRowContent, FalseContent: TableRowContent {
    public typealias TableRowValue = TrueContent.TableRowValue
    public typealias TableRowBody = Never
    public var tableRowBody: Never { fatalError("_ConditionalContent has no body") }
}

@available(SwiftUI_v3_0, *)
extension _ConditionalContent where TrueContent: TableRowContent, FalseContent: TableRowContent {
    public init(storage: Storage) {
        self.init(rowStorage: storage)
    }
}

extension _ConditionalContent: PrimitiveTableRows where TrueContent: TableRowContent, FalseContent: TableRowContent {
    func appendRows(to values: inout [Any]) {
        switch storage {
        case let .trueContent(content): collectRows(content, into: &values)
        case let .falseContent(content): collectRows(content, into: &values)
        }
    }
}

@available(SwiftUI_v3_0, *)
extension Optional: TableRowContent where Wrapped: TableRowContent {
    public typealias TableRowValue = Wrapped.TableRowValue
    public typealias TableRowBody = Never
    public var tableRowBody: Never { fatalError("Optional has no row body") }
}

extension Optional: PrimitiveTableRows where Wrapped: TableRowContent {
    func appendRows(to values: inout [Any]) {
        if let content = self {
            collectRows(content, into: &values)
        }
    }
}

@available(SwiftUI_v3_0, *)
public protocol DynamicTableRowContent: TableRowContent {
    associatedtype Data: Collection
    var data: Data { get }
}

@available(SwiftUI_v3_0, *)
extension ForEach: TableRowContent where Content: TableRowContent {
    public typealias TableRowValue = Content.TableRowValue
    public typealias TableRowBody = Never
    public var tableRowBody: Never { fatalError("ForEach has no row body") }
}

extension ForEach: PrimitiveTableRows where Content: TableRowContent {
    func appendRows(to values: inout [Any]) {
        for element in data {
            collectRows(content(element), into: &values)
        }
    }
}

@available(SwiftUI_v3_0, *)
extension ForEach: DynamicTableRowContent where Content: TableRowContent {}

@available(SwiftUI_v3_0, *)
extension ForEach where Content: TableRowContent {
    public init<V>(
        _ data: Data,
        id: KeyPath<Data.Element, ID>,
        @TableRowBuilder<V> content: @escaping (Data.Element) -> Content
    ) where V == Content.TableRowValue {
        self.init(data, idGenerator: .keyPath(id), content: content)
    }

    public init<V>(_ data: Data, @TableRowBuilder<V> content: @escaping (Data.Element) -> Content)
    where ID == Data.Element.ID, V == Content.TableRowValue, Data.Element: Identifiable {
        self.init(data, idGenerator: .keyPath(\Data.Element.id), content: content)
    }
}

@available(SwiftUI_v3_0, *)
extension Section: TableRowContent where Parent: TableRowContent, Content: TableRowContent, Footer: TableRowContent {
    public typealias TableRowValue = Content.TableRowValue
    public typealias TableRowBody = Never
    public var tableRowBody: Never { fatalError("Section has no row body") }
}

extension Section: PrimitiveTableRows where Parent: TableRowContent, Content: TableRowContent, Footer: TableRowContent {
    func appendRows(to values: inout [Any]) {
        collectRows(content, into: &values)
    }
}

@available(SwiftUI_v3_0, *)
extension Section where Parent: TableRowContent, Content: TableRowContent, Footer: TableRowContent {
    public init<V, H>(@TableRowBuilder<V> content: () -> Content, @ViewBuilder header: () -> H)
    where Parent == TableHeaderRowContent<V, H>, Footer == EmptyTableRowContent<V>, V == Content.TableRowValue, H: View {
        self.init(header: TableHeaderRowContent(header: header()), content: content(), footer: EmptyTableRowContent<V>())
    }

    public init<V, S>(_ title: S, @TableRowBuilder<V> content: () -> Content)
    where Parent == TableHeaderRowContent<V, Text>, Footer == EmptyTableRowContent<V>, V == Content.TableRowValue,
          S: StringProtocol {
        self.init(header: TableHeaderRowContent(header: Text(title)), content: content(), footer: EmptyTableRowContent<V>())
    }

    public init<V>(@TableRowBuilder<V> content: () -> Content)
    where Parent == EmptyTableRowContent<V>, Footer == EmptyTableRowContent<V>, V == Content.TableRowValue {
        self.init(header: EmptyTableRowContent<V>(), content: content(), footer: EmptyTableRowContent<V>())
    }
}

// MARK: - Row modifiers

@available(SwiftUI_v3_0, *)
@MainActor
@preconcurrency
public protocol _TableRowContentModifier {
    associatedtype Body: _TableRowContentModifier
}

@available(SwiftUI_v3_0, *)
extension Never: _TableRowContentModifier {}

@available(SwiftUI_v3_0, *)
public struct ItemProviderTableRowModifier: _TableRowContentModifier {
    public typealias Body = Never
}

@available(SwiftUI_v3_0, *)
public struct OnInsertTableRowModifier: _TableRowContentModifier {
    public typealias Body = Never
}

@available(SwiftUI_v3_0, *)
public struct _HoverTableRowModifier: _TableRowContentModifier {
    public typealias Body = Never
}

@available(SwiftUI_v3_0, *)
extension ModifiedContent: TableRowContent where Content: TableRowContent, Modifier: _TableRowContentModifier {
    public typealias TableRowValue = Content.TableRowValue
    public typealias TableRowBody = Never
    public var tableRowBody: Never { fatalError("ModifiedContent has no row body") }
}

extension ModifiedContent: PrimitiveTableRows where Content: TableRowContent, Modifier: _TableRowContentModifier {
    func appendRows(to values: inout [Any]) {
        collectRows(content, into: &values)
    }
}

@available(SwiftUI_v3_0, *)
extension TableRowContent {
    public func itemProvider(
        _ action: (() -> NSItemProvider?)?
    ) -> ModifiedContent<Self, ItemProviderTableRowModifier> {
        ModifiedContent(content: self, modifier: ItemProviderTableRowModifier())
    }

    public func onHover(perform action: @escaping (Bool) -> Void) -> some TableRowContent<Self.TableRowValue> {
        ModifiedContent(content: self, modifier: _HoverTableRowModifier())
    }
}

@available(SwiftUI_v3_0, *)
extension DynamicTableRowContent {
    public func onInsert(
        of supportedContentTypes: [UTType],
        perform action: @escaping (Int, [NSItemProvider]) -> Void
    ) -> ModifiedContent<Self, OnInsertTableRowModifier> {
        ModifiedContent(content: self, modifier: OnInsertTableRowModifier())
    }
}

// MARK: - Tables with rows

@available(SwiftUI_v3_0, *)
extension Table {
    public init(
        of valueType: Value.Type,
        @TableColumnBuilder<Value, Never> columns: () -> Columns,
        @TableRowBuilder<Value> rows: () -> Rows
    ) {
        self.init(tableRows: rows(), tableColumns: columns())
    }

    public init(
        of valueType: Value.Type,
        selection: Binding<Set<Value.ID>>,
        @TableColumnBuilder<Value, Never> columns: () -> Columns,
        @TableRowBuilder<Value> rows: () -> Rows
    ) {
        self.init(tableRows: rows(), tableColumns: columns())
        selected = { selection.wrappedValue }
        select = { selection.wrappedValue = $0 }
        allowsMultipleSelection = true
    }

    public init<Sort>(
        selection: Binding<Set<Value.ID>>,
        sortOrder: Binding<[Sort]>,
        @TableColumnBuilder<Value, Sort> columns: () -> Columns,
        @TableRowBuilder<Value> rows: () -> Rows
    ) where Sort: SortComparator, Columns.TableRowValue == Sort.Compared {
        self.init(tableRows: rows(), tableColumns: columns())
        selected = { selection.wrappedValue }
        select = { selection.wrappedValue = $0 }
        allowsMultipleSelection = true
        follow(sortOrder)
    }
}
#endif
