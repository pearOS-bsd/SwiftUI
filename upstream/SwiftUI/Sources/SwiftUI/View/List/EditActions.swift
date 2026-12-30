//
//  EditActions.swift
//  SwiftUI
//
//  pearOS (BSD-2-Clause). List with a binding and edit actions. A move goes to
//  the binding through the rows' move trait.

public import Foundation
public import SwiftUICore

@available(SwiftUI_v4_0, *)
public struct EditActions<Data>: OptionSet {
    public let rawValue: Int

    public init(rawValue: Int) {
        self.rawValue = rawValue
    }
}

@available(SwiftUI_v4_0, *)
extension EditActions: Sendable {}

@available(SwiftUI_v4_0, *)
extension EditActions where Data: MutableCollection {
    public static var move: EditActions<Data> { .init(rawValue: 1) }
}

/// The identifiers of a collection's elements, each with its place.
@available(SwiftUI_v4_0, *)
public struct IndexedIdentifierCollection<Base, ID>: RandomAccessCollection
    where Base: RandomAccessCollection, ID: Hashable {
    public struct Element {
        var index: Base.Index
        var id: ID
    }

    var base: Base
    var identifier: (Base.Element) -> ID

    public var startIndex: Int { 0 }
    public var endIndex: Int { base.count }

    public subscript(position: Int) -> Element {
        let index = base.index(base.startIndex, offsetBy: position)
        return Element(index: index, id: identifier(base[index]))
    }
}

@available(SwiftUI_v4_0, *)
public struct EditableCollectionContent<Content, Data> {
    var content: Content
    var move: ((IndexSet, Int) -> Void)?
}

@available(SwiftUI_v4_0, *)
extension EditableCollectionContent: View where Content: View {
    public var body: some View {
        content._trait(OnMoveTraitKey.self, move)
    }
}

@available(SwiftUI_v4_0, *)
extension List where SelectionValue == Never {
    nonisolated public init<Data, RowContent>(
        _ data: Binding<Data>,
        editActions: EditActions<Data>,
        @ViewBuilder rowContent: @escaping (Binding<Data.Element>) -> RowContent
    ) where Content == ForEach<IndexedIdentifierCollection<Data, Data.Element.ID>, Data.Element.ID, EditableCollectionContent<RowContent, Data>>,
        Data: MutableCollection, Data: RandomAccessCollection, RowContent: View,
        Data.Element: Identifiable, Data.Index: Hashable {
        nonisolated(unsafe) let data = data
        nonisolated(unsafe) let rowContent = rowContent
        let move: ((IndexSet, Int) -> Void)? = editActions.rawValue & 1 != 0
            ? { data.wrappedValue.move(fromOffsets: $0, toOffset: $1) }
            : nil
        self.init {
            ForEach(IndexedIdentifierCollection(base: data.wrappedValue, identifier: { $0.id }), id: \.id) { element in
                EditableCollectionContent<RowContent, Data>(content: rowContent(Binding(
                    get: { data.wrappedValue[element.index] },
                    set: { data.wrappedValue[element.index] = $0 }
                )), move: move)
            }
        }
    }
}
