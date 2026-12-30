//
//  DisclosureGroup.swift
//  SwiftUI
//
//  Added for pearOS (BSD-2-Clause): DisclosureGroup, OutlineGroup and the list of a tree.  The sizes are not yet
//  compared with Apple's.

public import SwiftUICore

// MARK: - DisclosureGroup

/// A view that shows or hides another view, based on the state of a disclosure control.
@available(SwiftUI_v2_0, *)
public struct DisclosureGroup<Label, Content>: View where Label: View, Content: View {
    var expansion: Binding<Bool>?
    var content: () -> Content
    var label: Label

    @State private var expanded = false

    public init(@ViewBuilder content: @escaping () -> Content, @ViewBuilder label: () -> Label) {
        self.content = content
        self.label = label()
    }

    public init(isExpanded: Binding<Bool>, @ViewBuilder content: @escaping () -> Content, @ViewBuilder label: () -> Label) {
        expansion = isExpanded
        self.content = content
        self.label = label()
    }

    public var body: some View {
        let isExpanded = expansion?.wrappedValue ?? expanded
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 12, height: 12)
                label
            }
            .contentShape(Rectangle())
            .onTapGesture {
                if let expansion {
                    expansion.wrappedValue = !expansion.wrappedValue
                } else {
                    expanded.toggle()
                }
            }
            if isExpanded {
                VStack(alignment: .leading, spacing: 4) {
                    content()
                }
                .padding(.leading, 16)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

@available(*, unavailable)
extension DisclosureGroup: Sendable {}

@available(SwiftUI_v2_0, *)
extension DisclosureGroup where Label == Text {
    nonisolated public init(_ titleKey: LocalizedStringKey, @ViewBuilder content: @escaping () -> Content) {
        self.init(content: content, label: { Text(titleKey) })
    }

    nonisolated public init(_ titleKey: LocalizedStringKey, isExpanded: Binding<Bool>, @ViewBuilder content: @escaping () -> Content) {
        self.init(isExpanded: isExpanded, content: content, label: { Text(titleKey) })
    }

    @_disfavoredOverload
    nonisolated public init<S>(_ label: S, @ViewBuilder content: @escaping () -> Content) where S: StringProtocol {
        let text = Text(label)
        self.init(content: content, label: { text })
    }

    @_disfavoredOverload
    nonisolated public init<S>(_ label: S, isExpanded: Binding<Bool>, @ViewBuilder content: @escaping () -> Content) where S: StringProtocol {
        let text = Text(label)
        self.init(isExpanded: isExpanded, content: content, label: { text })
    }
}

// MARK: - OutlineGroup

/// A structure that computes views and disclosure groups on demand from an underlying collection of tree-structured,
/// identified data.
@available(SwiftUI_v2_0, *)
public struct OutlineGroup<Data, ID, Parent, Leaf, Subgroup> where Data: RandomAccessCollection, ID: Hashable {
    var data: [Data.Element]
    var id: KeyPath<Data.Element, ID>
    var row: (Data.Element) -> AnyView
}

@available(*, unavailable)
extension OutlineGroup: Sendable {}

/// The children of a row of an outline.
@available(SwiftUI_v2_0, *)
public struct OutlineSubgroupChildren: View {
    var content: AnyView

    public var body: some View {
        content
    }
}

@available(*, unavailable)
extension OutlineSubgroupChildren: Sendable {}

private struct OutlineRows<Element, ID>: View where ID: Hashable {
    var data: [Element]
    var id: KeyPath<Element, ID>
    var row: (Element) -> AnyView

    var body: some View {
        ForEach(data, id: id) { element in
            row(element)
        }
    }
}

@available(SwiftUI_v2_0, *)
extension OutlineGroup: View where Parent: View, Leaf: View, Subgroup: View {
    public var body: some View {
        OutlineRows(data: data, id: id, row: row)
    }
}

/// The row of an element: a leaf, or a disclosure group over its children.
private func outlineRow<Element, Data, ID, Leaf>(
    id: KeyPath<Element, ID>,
    children: KeyPath<Element, Data?>,
    content: @escaping (Element) -> Leaf
) -> (Element) -> AnyView where Data: RandomAccessCollection, Data.Element == Element, ID: Hashable, Leaf: View {
    { element in
        guard let subelements = element[keyPath: children] else {
            return AnyView(content(element))
        }
        return AnyView(DisclosureGroup {
            OutlineSubgroupChildren(content: AnyView(OutlineRows(
                data: Array(subelements),
                id: id,
                row: outlineRow(id: id, children: children, content: content)
            )))
        } label: {
            content(element)
        })
    }
}

@available(SwiftUI_v2_0, *)
extension OutlineGroup where ID == Data.Element.ID, Parent: View, Parent == Leaf, Subgroup == DisclosureGroup<Parent, OutlineSubgroupChildren>, Data.Element: Identifiable {
    public init<DataElement>(_ root: DataElement, children: KeyPath<DataElement, Data?>, @ViewBuilder content: @escaping (DataElement) -> Leaf) where ID == DataElement.ID, DataElement: Identifiable, DataElement == Data.Element {
        data = [root]
        id = \Data.Element.id
        row = outlineRow(id: \Data.Element.id, children: children, content: content)
    }

    public init<DataElement>(_ data: Data, children: KeyPath<DataElement, Data?>, @ViewBuilder content: @escaping (DataElement) -> Leaf) where ID == DataElement.ID, DataElement: Identifiable, DataElement == Data.Element {
        self.data = Array(data)
        id = \Data.Element.id
        row = outlineRow(id: \Data.Element.id, children: children, content: content)
    }
}

@available(SwiftUI_v2_0, *)
extension OutlineGroup where Parent: View, Parent == Leaf, Subgroup == DisclosureGroup<Parent, OutlineSubgroupChildren> {
    public init<DataElement>(_ root: DataElement, id: KeyPath<DataElement, ID>, children: KeyPath<DataElement, Data?>, @ViewBuilder content: @escaping (DataElement) -> Leaf) where DataElement == Data.Element {
        data = [root]
        self.id = id
        row = outlineRow(id: id, children: children, content: content)
    }

    public init<DataElement>(_ data: Data, id: KeyPath<DataElement, ID>, children: KeyPath<DataElement, Data?>, @ViewBuilder content: @escaping (DataElement) -> Leaf) where DataElement == Data.Element {
        self.data = Array(data)
        self.id = id
        row = outlineRow(id: id, children: children, content: content)
    }
}

// MARK: - List of a tree

@available(SwiftUI_v2_0, *)
extension List where SelectionValue == Never {
    @MainActor
    @preconcurrency
    public init<Data, RowContent>(_ data: Data, children: KeyPath<Data.Element, Data?>, @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent) where Content == OutlineGroup<Data, Data.Element.ID, RowContent, RowContent, DisclosureGroup<RowContent, OutlineSubgroupChildren>>, Data: RandomAccessCollection, RowContent: View, Data.Element: Identifiable {
        self.init {
            OutlineGroup(data, children: children, content: rowContent)
        }
    }
}

// MARK: - Lists of data with a required selection

@available(SwiftUI_v1_0, *)
extension List {
    @_disfavoredOverload
    @MainActor
    @preconcurrency
    public init<Data, RowContent>(_ data: Data, selection: Binding<SelectionValue>, @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent) where Content == ForEach<Data, Data.Element.ID, RowContent>, Data: RandomAccessCollection, RowContent: View, Data.Element: Identifiable {
        self.init(selection: selection) {
            ForEach(data, content: rowContent)
        }
    }

    @_disfavoredOverload
    @MainActor
    @preconcurrency
    public init<Data, ID, RowContent>(_ data: Data, id: KeyPath<Data.Element, ID>, selection: Binding<SelectionValue>, @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent) where Content == ForEach<Data, ID, RowContent>, Data: RandomAccessCollection, ID: Hashable, RowContent: View {
        self.init(selection: selection) {
            ForEach(data, id: id, content: rowContent)
        }
    }
}
