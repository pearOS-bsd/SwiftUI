//
//  EnvironmentAdditions.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).  EnvironmentValues keys Mac applications import.

#if os(macOS)

import AppKit
@_spi(ForSwiftUIOnly)
public import SwiftUICore

// MARK: - List metrics

private struct MinListRowHeightKey: EnvironmentKey {
    static var defaultValue: CGFloat? { nil }
}

private struct MinListHeaderHeightKey: EnvironmentKey {
    static var defaultValue: CGFloat? { nil }
}

@available(SwiftUI_v1_0, *)
extension EnvironmentValues {
    /// What a program set, or 24 pt: the value Apple's gives on macOS 26 (tests/names).
    public var defaultMinListRowHeight: CGFloat {
        get { self[MinListRowHeightKey.self] ?? 24 }
        set { self[MinListRowHeightKey.self] = newValue }
    }

    public var defaultMinListHeaderHeight: CGFloat? {
        get { self[MinListHeaderHeightKey.self] }
        set { self[MinListHeaderHeightKey.self] = newValue }
    }

    var setMinListRowHeight: CGFloat? { self[MinListRowHeightKey.self] }
}

// MARK: - Undo manager

private struct UndoManagerKey: EnvironmentKey {
    static var defaultValue: UndoManager? { nil }
}

@available(SwiftUI_v1_0, *)
extension EnvironmentValues {
    /// The window's, set by the hosting view.
    public var undoManager: UndoManager? {
        get { self[UndoManagerKey.self] }
    }

    mutating func setUndoManager(_ manager: UndoManager?) {
        self[UndoManagerKey.self] = manager
    }
}

// MARK: - Sidebar row size

@available(SwiftUI_v5_0, *)
public enum SidebarRowSize: Sendable, Hashable {
    case small, medium, large

    /// The size chosen in System Settings.
    static var system: SidebarRowSize {
        switch UserDefaults.standard.integer(forKey: "NSTableViewDefaultSizeMode") {
        case 1: .small
        case 3: .large
        default: .medium
        }
    }
}

private struct SidebarRowSizeKey: EnvironmentKey {
    static var defaultValue: SidebarRowSize? { nil }
}

@available(SwiftUI_v5_0, *)
extension EnvironmentValues {
    public var sidebarRowSize: SidebarRowSize {
        get { self[SidebarRowSizeKey.self] ?? .system }
        set { self[SidebarRowSizeKey.self] = newValue }
    }
}

// MARK: - Badge prominence

@available(SwiftUI_v5_0, *)
public struct BadgeProminence: Hashable, Sendable {
    var rank: Int

    public static let decreased = BadgeProminence(rank: -1)
    public static let standard = BadgeProminence(rank: 0)
    public static let increased = BadgeProminence(rank: 1)
}

private struct BadgeProminenceKey: EnvironmentKey {
    static var defaultValue: BadgeProminence { .standard }
}

@available(SwiftUI_v5_0, *)
extension EnvironmentValues {
    public var badgeProminence: BadgeProminence {
        get { self[BadgeProminenceKey.self] }
        set { self[BadgeProminenceKey.self] = newValue }
    }
}

// MARK: - Sheets

private struct SheetPresentedKey: EnvironmentKey {
    static var defaultValue: Bool { false }
}

extension EnvironmentValues {
    @_spi(Private)
    public var isSheetPresented: Bool {
        get { self[SheetPresentedKey.self] }
    }

    mutating func setSheetPresented() {
        self[SheetPresentedKey.self] = true
    }
}

// MARK: - Search

@available(SwiftUI_v3_0, *)
@MainActor
@preconcurrency
public struct DismissSearchAction {
    var dismiss: (() -> Void)?

    public func callAsFunction() {
        dismiss?()
    }
}

private struct SearchingKey: EnvironmentKey {
    static var defaultValue: Bool { false }
}

private struct DismissSearchKey: EnvironmentKey {
    static var defaultValue: (() -> Void)? { nil }
}

@available(SwiftUI_v3_0, *)
extension EnvironmentValues {
    public var isSearching: Bool {
        get { self[SearchingKey.self] }
    }

    public var dismissSearch: DismissSearchAction {
        DismissSearchAction(dismiss: self[DismissSearchKey.self])
    }

    mutating func setSearch(active: Bool, dismiss: @escaping () -> Void) {
        self[SearchingKey.self] = active
        self[DismissSearchKey.self] = dismiss
    }
}

// MARK: - navigationSubtitle

@available(SwiftUI_v2_0, *)
extension View {
    nonisolated public func navigationSubtitle(_ subtitle: Text) -> some View {
        modifier(SubtitleModifier(subtitle: subtitle))
    }

    nonisolated public func navigationSubtitle(_ subtitleKey: LocalizedStringKey) -> some View {
        modifier(SubtitleModifier(subtitle: Text(subtitleKey)))
    }

    @_disfavoredOverload
    nonisolated public func navigationSubtitle<S>(_ subtitle: S) -> some View where S: StringProtocol {
        modifier(SubtitleModifier(subtitle: Text(subtitle)))
    }
}

private struct SubtitleModifier: ViewModifier {
    var subtitle: Text

    func body(content: Content) -> some View {
        content.background(
            PlatformItemListReader(flags: AllPlatformItemListFlags.self) { list in
                SubtitleHost(subtitle: list.items.first?.text?.string ?? "")
            } source: {
                subtitle
            }
        )
    }
}

private struct SubtitleHost: NSViewRepresentable {
    var subtitle: String

    func makeNSView(context: Context) -> NSView { NSView() }

    func updateNSView(_ view: NSView, context: Context) {
        let subtitle = subtitle
        DispatchQueue.main.async {
            view.window?.subtitle = subtitle
        }
    }
}

#endif
