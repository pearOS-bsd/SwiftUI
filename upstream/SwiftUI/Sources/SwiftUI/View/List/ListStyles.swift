//
//  ListStyles.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).  The numbers were measured against Apple's SwiftUI on macOS 26.7.2
//  (tests/probe-lists).

@_spi(ForSwiftUIOnly)
public import SwiftUICore

// MARK: - ListStyle

/// A protocol that describes the behavior and appearance of a list.
///
/// Apple's requirements are private, so programs use the styles below and do not write their own.
@available(SwiftUI_v1_0, *)
@MainActor
@preconcurrency
public protocol ListStyle {}

/// The list style that describes a platform's default behavior and appearance for a list.
@available(SwiftUI_v1_0, *)
public struct DefaultListStyle: ListStyle {
    nonisolated public init() {}
}

/// The list style that describes the behavior and appearance of a plain list.
@available(SwiftUI_v1_0, *)
public struct PlainListStyle: ListStyle {
    nonisolated public init() {}
}

/// The list style that describes the behavior and appearance of an inset list.
@available(SwiftUI_v2_0, *)
public struct InsetListStyle: ListStyle {
    var alternates = false

    nonisolated public init() {}

    nonisolated public init(alternatesRowBackgrounds: Bool) {
        alternates = alternatesRowBackgrounds
    }
}

/// The list style that describes the behavior and appearance of a sidebar list.
@available(SwiftUI_v2_0, *)
public struct SidebarListStyle: ListStyle {
    nonisolated public init() {}
}

/// The list style that describes the behavior and appearance of a list with standard border.
@available(SwiftUI_v3_0, *)
public struct BorderedListStyle: ListStyle {
    var alternates = false

    nonisolated public init() {}

    nonisolated public init(alternatesRowBackgrounds: Bool) {
        alternates = alternatesRowBackgrounds
    }
}

@available(SwiftUI_v1_0, *)
extension ListStyle where Self == DefaultListStyle {
    @MainActor
    @preconcurrency
    public static var automatic: DefaultListStyle { .init() }
}

@available(SwiftUI_v1_0, *)
extension ListStyle where Self == PlainListStyle {
    @MainActor
    @preconcurrency
    public static var plain: PlainListStyle { .init() }
}

@available(SwiftUI_v2_0, *)
extension ListStyle where Self == InsetListStyle {
    @MainActor
    @preconcurrency
    public static var inset: InsetListStyle { .init() }
}

@available(SwiftUI_v2_0, *)
extension ListStyle where Self == SidebarListStyle {
    @MainActor
    @preconcurrency
    public static var sidebar: SidebarListStyle { .init() }
}

@available(SwiftUI_v3_0, *)
extension ListStyle where Self == BorderedListStyle {
    @MainActor
    @preconcurrency
    public static var bordered: BorderedListStyle { .init() }
}

// MARK: - AlternatingRowBackgroundBehavior

/// Whether rows of a list or table have alternating backgrounds.
@available(SwiftUI_v5_0, *)
public struct AlternatingRowBackgroundBehavior: Hashable, Sendable {
    private var value: Int8

    public static let automatic = AlternatingRowBackgroundBehavior(value: 0)
    public static let enabled = AlternatingRowBackgroundBehavior(value: 1)
    public static let disabled = AlternatingRowBackgroundBehavior(value: 2)
}

private struct AlternatingRowBackgroundsKey: EnvironmentKey {
    static var defaultValue: Bool? { nil }
}

extension EnvironmentValues {
    /// Set by `alternatingRowBackgrounds(_:)` and by the list styles that take the flag.
    var alternatesRowBackgrounds: Bool? {
        get { self[AlternatingRowBackgroundsKey.self] }
        set { self[AlternatingRowBackgroundsKey.self] = newValue }
    }
}

// MARK: - ListAppearance

enum ListAppearance {
    case inset, plain, sidebar, bordered
}

private struct ListAppearanceKey: EnvironmentKey {
    static var defaultValue: ListAppearance { .inset }
}

private struct ScrollContentBackgroundKey: EnvironmentKey {
    static var defaultValue: Visibility { .automatic }
}

extension EnvironmentValues {
    var listAppearance: ListAppearance {
        get { self[ListAppearanceKey.self] }
        set { self[ListAppearanceKey.self] = newValue }
    }

    var scrollContentBackgroundVisibility: Visibility {
        get { self[ScrollContentBackgroundKey.self] }
        set { self[ScrollContentBackgroundKey.self] = newValue }
    }
}

@available(SwiftUI_v1_0, *)
extension View {
    /// Sets the style for lists within this view.
    nonisolated public func listStyle<S>(_ style: S) -> some View where S: ListStyle {
        let appearance: ListAppearance = switch S.self {
        case is PlainListStyle.Type: .plain
        case is SidebarListStyle.Type: .sidebar
        case is BorderedListStyle.Type: .bordered
        default: .inset
        }
        let alternates = (style as? InsetListStyle)?.alternates == true
            || (style as? BorderedListStyle)?.alternates == true
        return environment(\.listAppearance, appearance)
            .transformEnvironment(\.alternatesRowBackgrounds) { value in
                if alternates, value == nil {
                    value = true
                }
            }
    }

    /// Sets whether the rows of lists within this view have alternating backgrounds.
    @available(SwiftUI_v5_0, *)
    nonisolated public func alternatingRowBackgrounds(_ behavior: AlternatingRowBackgroundBehavior = .enabled) -> some View {
        environment(\.alternatesRowBackgrounds, behavior == .automatic ? nil : behavior == .enabled)
    }

    /// Specifies the visibility of the background for scrollable views within this view.
    @available(SwiftUI_v4_0, *)
    nonisolated public func scrollContentBackground(_ visibility: Visibility) -> some View {
        environment(\.scrollContentBackgroundVisibility, visibility)
    }
}

// MARK: - ListRowBackgroundTraitKey

@available(SwiftUI_v1_0, *)
@usableFromInline
struct ListRowBackgroundTraitKey: _ViewTraitKey {
    @usableFromInline
    static var defaultValue: AnyView? { nil }
}

@available(*, unavailable)
extension ListRowBackgroundTraitKey: Sendable {}

@available(SwiftUI_v1_0, *)
extension View {
    /// Places a custom background view behind a list row item.
    @inlinable
    nonisolated public func listRowBackground<V>(_ view: V?) -> some View where V: View {
        _trait(ListRowBackgroundTraitKey.self, view.map { AnyView($0) })
    }
}

// MARK: - ListRowSeparatorTraitKey

/// The separators of a row that are hidden, and the colour of those that are not.
struct ListRowSeparatorTraitKey: _ViewTraitKey {
    struct Value {
        var hidden: VerticalEdge.Set = []
        var tint: Color?
    }

    static var defaultValue: Value { .init() }
}

extension ListRowSeparatorTraitKey: Sendable {}

// MARK: - listItemTint

@available(SwiftUI_v2_0, *)
public struct ListItemTint: Sendable {
    var color: Color

    public static func fixed(_ tint: Color) -> ListItemTint {
        ListItemTint(color: tint)
    }

    public static func preferred(_ tint: Color) -> ListItemTint {
        ListItemTint(color: tint)
    }

    public static let monochrome = ListItemTint(color: .primary)
}

@usableFromInline
struct ListItemTintTraitKey: _ViewTraitKey {
    @inlinable
    static var defaultValue: ListItemTint? { nil }

    @usableFromInline
    typealias Value = ListItemTint?
}

@available(SwiftUI_v2_0, *)
extension View {
    @inlinable
    nonisolated public func listItemTint(_ tint: ListItemTint?) -> some View {
        _trait(ListItemTintTraitKey.self, tint)
    }

    @inlinable
    nonisolated public func listItemTint(_ tint: Color?) -> some View {
        listItemTint(tint.map { .fixed($0) })
    }
}
