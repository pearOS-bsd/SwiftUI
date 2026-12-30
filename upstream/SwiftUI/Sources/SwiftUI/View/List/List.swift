//
//  List.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).  Public API as Apple's; the layout numbers were measured against
//  Apple's SwiftUI on macOS 26.7.2 (tests/probe-lists).
//
//  Apple backs the macOS List with an NSTableView.  Here it is a ScrollView over a column of rows made
//  from the sections of the content.  All rows are created at once (no reuse yet).

#if os(macOS)
import AppKit
#endif
@_spi(ForSwiftUIOnly)
public import Foundation
public import SwiftUICore

// MARK: - List

/// A container that presents rows of data arranged in a single column, optionally providing the ability
/// to select one or more members.
@available(SwiftUI_v1_0, *)
@MainActor
@preconcurrency
public struct List<SelectionValue, Content>: View where SelectionValue: Hashable, Content: View {
    var selection: ListSelection<SelectionValue>
    var content: Content

    /// Creates a list with the given content that supports selecting multiple rows.
    public init(selection: Binding<Set<SelectionValue>>?, @ViewBuilder content: () -> Content) {
        self.selection = selection.map { .multiple($0) } ?? .none
        self.content = content()
    }

    /// Creates a list with the given content that supports selecting a single row.
    public init(selection: Binding<SelectionValue?>?, @ViewBuilder content: () -> Content) {
        self.selection = selection.map { .optional($0) } ?? .none
        self.content = content()
    }

    /// Creates a list with the given content that always has one selected row.
    @_disfavoredOverload
    public init(selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content) {
        self.selection = .required(selection)
        self.content = content()
    }

    public var body: some View {
        ListBody(selection: selection, content: content)
    }
}

@available(*, unavailable)
extension List: Sendable {}

enum ListSelection<Value: Hashable> {
    case none
    case optional(Binding<Value?>)
    case required(Binding<Value>)
    case multiple(Binding<Set<Value>>)

    func contains(_ value: Value) -> Bool {
        switch self {
        case .none: false
        case let .optional(binding): binding.wrappedValue == value
        case let .required(binding): binding.wrappedValue == value
        case let .multiple(binding): binding.wrappedValue.contains(value)
        }
    }

    func select(_ value: Value, extending: Bool) {
        switch self {
        case .none:
            break
        case let .optional(binding):
            binding.wrappedValue = value
        case let .required(binding):
            binding.wrappedValue = value
        case let .multiple(binding):
            if !extending {
                binding.wrappedValue = [value]
            } else if binding.wrappedValue.contains(value) {
                binding.wrappedValue.remove(value)
            } else {
                binding.wrappedValue.insert(value)
            }
        }
    }
}

// MARK: - Data initializers

@available(SwiftUI_v1_0, *)
extension List {
    @_alwaysEmitIntoClient
    @MainActor
    @preconcurrency
    public init<Data, RowContent>(
        _ data: Data,
        selection: Binding<Set<SelectionValue>>?,
        @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent
    ) where Content == ForEach<Data, Data.Element.ID, RowContent>, Data: RandomAccessCollection, RowContent: View, Data.Element: Identifiable {
        self.init(selection: selection) {
            ForEach(data, content: rowContent)
        }
    }

    @_alwaysEmitIntoClient
    @MainActor
    @preconcurrency
    public init<Data, RowContent>(
        _ data: Data,
        selection: Binding<SelectionValue?>?,
        @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent
    ) where Content == ForEach<Data, Data.Element.ID, RowContent>, Data: RandomAccessCollection, RowContent: View, Data.Element: Identifiable {
        self.init(selection: selection) {
            ForEach(data, content: rowContent)
        }
    }

    @_alwaysEmitIntoClient
    @MainActor
    @preconcurrency
    public init<Data, ID, RowContent>(
        _ data: Data,
        id: KeyPath<Data.Element, ID>,
        selection: Binding<Set<SelectionValue>>?,
        @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent
    ) where Content == ForEach<Data, ID, RowContent>, Data: RandomAccessCollection, ID: Hashable, RowContent: View {
        self.init(selection: selection) {
            ForEach(data, id: id, content: rowContent)
        }
    }

    @_alwaysEmitIntoClient
    @MainActor
    @preconcurrency
    public init<Data, ID, RowContent>(
        _ data: Data,
        id: KeyPath<Data.Element, ID>,
        selection: Binding<SelectionValue?>?,
        @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent
    ) where Content == ForEach<Data, ID, RowContent>, Data: RandomAccessCollection, ID: Hashable, RowContent: View {
        self.init(selection: selection) {
            ForEach(data, id: id, content: rowContent)
        }
    }

    @_alwaysEmitIntoClient
    @_semantics("swiftui.requires_constant_range")
    @MainActor
    @preconcurrency
    public init<RowContent>(
        _ data: Range<Int>,
        selection: Binding<SelectionValue?>?,
        @ViewBuilder rowContent: @escaping (Int) -> RowContent
    ) where Content == ForEach<Range<Int>, Int, RowContent>, RowContent: View {
        self.init(selection: selection) {
            ForEach(data, content: rowContent)
        }
    }
}

@available(SwiftUI_v1_0, *)
extension List where SelectionValue == Never {
    /// Creates a list with the given content.
    @MainActor
    @preconcurrency
    public init(@ViewBuilder content: () -> Content) {
        selection = .none
        self.content = content()
    }

    @_alwaysEmitIntoClient
    @MainActor
    @preconcurrency
    public init<Data, RowContent>(
        _ data: Data,
        @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent
    ) where Content == ForEach<Data, Data.Element.ID, RowContent>, Data: RandomAccessCollection, RowContent: View, Data.Element: Identifiable {
        self.init {
            ForEach(data, content: rowContent)
        }
    }

    @_alwaysEmitIntoClient
    @MainActor
    @preconcurrency
    public init<Data, ID, RowContent>(
        _ data: Data,
        id: KeyPath<Data.Element, ID>,
        @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent
    ) where Content == ForEach<Data, ID, RowContent>, Data: RandomAccessCollection, ID: Hashable, RowContent: View {
        self.init {
            ForEach(data, id: id, content: rowContent)
        }
    }

    @_alwaysEmitIntoClient
    @_semantics("swiftui.requires_constant_range")
    @MainActor
    @preconcurrency
    public init<RowContent>(
        _ data: Range<Int>,
        @ViewBuilder rowContent: @escaping (Int) -> RowContent
    ) where Content == ForEach<Range<Int>, Int, RowContent>, RowContent: View {
        self.init {
            ForEach(data, content: rowContent)
        }
    }
}

// MARK: - ListMetrics

private struct ListMetrics {
    var row: (leading: CGFloat, trailing: CGFloat, vertical: CGFloat, minHeight: CGFloat)
    var header: (leading: CGFloat, trailing: CGFloat, top: CGFloat, bottom: CGFloat, minHeight: CGFloat)
    var separators: Bool
    var separatorMargin: (leading: CGFloat, trailing: CGFloat)

    init(_ appearance: ListAppearance) {
        switch appearance {
        case .inset:
            row = (16, 16, 4, 24)
            header = (16, 16, 9, 9, 28)
            separators = true
            separatorMargin = (16, 16)
        case .plain:
            row = (8, 9, 4, 24)
            header = (8, 9, 9, 9, 28)
            separators = true
            separatorMargin = (0, 0)
        case .bordered:
            row = (6, 6, 4, 24)
            header = (6, 6, 9, 9, 28)
            separators = true
            separatorMargin = (6, 6)
        case .sidebar:
            row = (16, 16, 4, 32)
            header = (14, 16, 17.5, 4.5, 32)
            separators = false
            separatorMargin = (0, 0)
        }
    }
}

// MARK: - ListBody

private struct ListBody<SelectionValue, Content>: View where SelectionValue: Hashable, Content: View {
    var selection: ListSelection<SelectionValue>
    var content: Content

    @Environment(\.listAppearance) private var appearance
    @Environment(\.alternatesRowBackgrounds) private var alternates
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.setMinListRowHeight) private var setMinRowHeight
    @Environment(\.scrollContentBackgroundVisibility) private var backgroundVisibility

    private var background: Color {
        guard backgroundVisibility != .hidden else { return .clear }
        return switch (appearance, colorScheme == .dark) {
        case (.sidebar, false): Color(.sRGB, white: 0.941, opacity: 1)
        case (.sidebar, true): Color(.sRGB, white: 0.16, opacity: 1)
        case (_, false): .white
        case (_, true): Color(.sRGB, white: 0.118, opacity: 1)
        }
    }

    var body: some View {
        let appearance = appearance
        let bordered = appearance == .bordered
        let border = Color.primary.opacity(0.2)
        ScrollView {
            Group(sections: content) { sections in
                VStack(spacing: 0) {
                    ForEach(sections.indices, id: \.self) { index in
                        section(sections, at: index)
                    }
                }
            }
        }
        .padding(bordered ? 1 : 0)
        .background(background)
        .overlay {
            if bordered {
                Rectangle().strokeBorder(border, lineWidth: 1)
            }
        }
    }

    /// Space above a section and, for the inset style, between a pinned first header and the rows.
    private func gaps(_ sections: SectionCollection, at index: Int) -> (before: CGFloat, afterHeader: CGFloat) {
        let hasHeader = !sections[index].header.isEmpty
        switch appearance {
        case .inset:
            if index > 0 { return (20, 0) }
            return hasHeader ? (0, 10) : (10, 0)
        case .plain, .bordered:
            return (0, 0)
        case .sidebar:
            if index == 0 { return (hasHeader ? 0 : 10, 0) }
            return (hasHeader ? 0 : 13, 0)
        }
    }

    @ViewBuilder
    private func section(_ sections: SectionCollection, at index: Int) -> some View {
        let metrics = ListMetrics(appearance)
        let section = sections[index]
        let header = section.header
        let footer = section.footer
        let rows = section.content
        let gap = gaps(sections, at: index)
        let isLast = index == sections.count - 1
        // Apple's sidebar does not show footers.
        let showsFooter = appearance != .sidebar && !footer.isEmpty

        if gap.before > 0 {
            Color.clear.frame(height: gap.before)
        }
        ForEach(header) { item in
            headerRow(item, metrics: metrics)
        }
        if gap.afterHeader > 0 {
            Color.clear.frame(height: gap.afterHeader)
        }
        ForEach(rows) { item in
            row(item, metrics: metrics, isLast: isLast && !showsFooter && item.id == rows.last?.id,
                hiddenBelow: separatorHidden(above: item, in: rows),
                odd: alternates == true && (rows.firstIndex { $0.id == item.id }.map { rows.distance(from: rows.startIndex, to: $0) % 2 == 1 } ?? false))
        }
        if showsFooter {
            ForEach(footer) { item in
                headerRow(item, metrics: metrics, separator: !isLast || item.id != footer.last?.id)
            }
        }
    }

    private func headerRow(_ item: Subview, metrics: ListMetrics, separator: Bool = true) -> some View {
        ContainerRowLayout(
            leading: metrics.header.leading,
            trailing: metrics.header.trailing,
            top: metrics.header.top,
            bottom: metrics.header.bottom,
            minHeight: metrics.header.minHeight
        ) {
            item
        }
        .overlay(alignment: .bottom) {
            if metrics.separators, separator {
                separatorLine(metrics)
            }
        }
    }

    private func row(_ item: Subview, metrics: ListMetrics, isLast: Bool, hiddenBelow: Bool, odd: Bool) -> some View {
        let insets = item[ListRowInsetsTraitKey.self]
        let tag: SelectionValue? = item.containerValues.tag(for: SelectionValue.self)
        let isSelected = tag.map { selection.contains($0) } ?? false
        // Custom insets are measured from the row, inside the list's own margin.
        let margin: CGFloat = appearance == .inset || appearance == .sidebar ? 10 : 0
        return ContainerRowLayout(
            leading: insets.map { $0.leading + margin } ?? metrics.row.leading,
            trailing: insets.map { $0.trailing + margin } ?? metrics.row.trailing,
            top: insets?.top ?? metrics.row.vertical,
            bottom: insets?.bottom ?? metrics.row.vertical,
            minHeight: setMinRowHeight ?? metrics.row.minHeight
        ) {
            if let badge = item[BadgeTraitKey.self] {
                HStack {
                    item
                    Spacer(minLength: 8)
                    badge.foregroundStyle(isSelected ? .primary : .secondary)
                }
                .foregroundStyle(isSelected ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
            } else if isSelected {
                item.foregroundStyle(.white)
            } else {
                item
            }
        }
        .background {
            ZStack {
                if let custom = item[ListRowBackgroundTraitKey.self] {
                    custom
                } else if odd {
                    alternateColor.padding(.horizontal, margin)
                }
                if isSelected {
                    RoundedRectangle(cornerRadius: margin > 0 ? 6 : 0)
                        .fill(Color.accentColor)
                        .padding(.horizontal, margin)
                }
            }
        }
        .overlay(alignment: .bottom) {
            let separator = item[ListRowSeparatorTraitKey.self]
            if metrics.separators, !isLast, !hiddenBelow, !separator.hidden.contains(.bottom) {
                separatorLine(metrics, tint: separator.tint)
            }
        }
        .tint(item[ListItemTintTraitKey.self]?.color)
        .contentShape(Rectangle())
        .onTapGesture {
            guard let tag else { return }
            #if os(macOS)
            let extending = NSEvent.modifierFlags.contains(.command)
            // a click in a list takes the keyboard from a text field, as Apple's table does by taking it itself
            if let window = NSApp.keyWindow, window.firstResponder is NSText {
                window.makeFirstResponder(nil)
            }
            #else
            let extending = false
            #endif
            if isSelected, !extending, let reselect = item[ReselectionTraitKey.self] {
                reselect()
            }
            selection.select(tag, extending: extending)
        }
    }

    private var alternateColor: Color {
        #if os(macOS)
        Color(nsColor: NSColor.alternatingContentBackgroundColors.last ?? .clear)
        #else
        Color.primary.opacity(0.05)
        #endif
    }

    /// Whether the row under `item` hides its top separator, which is the one under `item`.
    private func separatorHidden(above item: Subview, in rows: SubviewsCollection) -> Bool {
        guard let index = rows.firstIndex(where: { $0.id == item.id }) else { return false }
        let next = rows.index(after: index)
        return next < rows.endIndex && rows[next][ListRowSeparatorTraitKey.self].hidden.contains(.top)
    }

    private func separatorLine(_ metrics: ListMetrics, tint: Color? = nil) -> some View {
        (tint ?? Color.primary.opacity(0.1))
            .frame(height: 1)
            .padding(.leading, metrics.separatorMargin.leading)
            .padding(.trailing, metrics.separatorMargin.trailing)
    }
}
