//
//  WindowStyles.swift
//  SwiftUI
//
//  Added for pearOS (BSD-2-Clause): window and window toolbar styles, window levels and the scene modifiers that set
//  them.

#if os(macOS)
import AppKit
public import SwiftUICore

// MARK: - Window toolbar styles

@available(SwiftUI_v2_0, *)
public protocol WindowToolbarStyle {
    associatedtype _Body: View
}

/// What one of our styles does to the window.
protocol WindowToolbarStyleRole {
    var toolbarStyle: NSWindow.ToolbarStyle { get }
    var showsTitle: Bool { get }
}

@available(SwiftUI_v2_0, *)
public struct DefaultWindowToolbarStyle: WindowToolbarStyle, WindowToolbarStyleRole {
    public typealias _Body = Never
    public init() {}
    var toolbarStyle: NSWindow.ToolbarStyle { .automatic }
    var showsTitle: Bool { true }
}

@available(SwiftUI_v2_0, *)
public struct UnifiedWindowToolbarStyle: WindowToolbarStyle, WindowToolbarStyleRole, Sendable {
    public typealias _Body = Never
    var showsTitle: Bool
    public init() { showsTitle = true }
    public init(showsTitle: Bool) { self.showsTitle = showsTitle }
    var toolbarStyle: NSWindow.ToolbarStyle { .unified }
}

@available(SwiftUI_v2_0, *)
public struct UnifiedCompactWindowToolbarStyle: WindowToolbarStyle, WindowToolbarStyleRole, Sendable {
    public typealias _Body = Never
    var showsTitle: Bool
    public init() { showsTitle = true }
    public init(showsTitle: Bool) { self.showsTitle = showsTitle }
    var toolbarStyle: NSWindow.ToolbarStyle { .unifiedCompact }
}

@available(SwiftUI_v2_0, *)
extension WindowToolbarStyle where Self == DefaultWindowToolbarStyle {
    public static var automatic: DefaultWindowToolbarStyle { .init() }
}

@available(SwiftUI_v2_0, *)
extension WindowToolbarStyle where Self == UnifiedWindowToolbarStyle {
    public static var unified: UnifiedWindowToolbarStyle { .init() }
    public static func unified(showsTitle: Bool) -> UnifiedWindowToolbarStyle { .init(showsTitle: showsTitle) }
}

@available(SwiftUI_v2_0, *)
extension WindowToolbarStyle where Self == UnifiedCompactWindowToolbarStyle {
    public static var unifiedCompact: UnifiedCompactWindowToolbarStyle { .init() }
    public static func unifiedCompact(showsTitle: Bool) -> UnifiedCompactWindowToolbarStyle { .init(showsTitle: showsTitle) }
}

// MARK: - Window styles

@available(SwiftUI_v2_0, *)
public protocol WindowStyle {
    associatedtype _Body: View
}

@available(SwiftUI_v2_0, *)
public struct DefaultWindowStyle: WindowStyle {
    public typealias _Body = Never
    public init() {}
}

@available(SwiftUI_v2_0, *)
public struct HiddenTitleBarWindowStyle: WindowStyle, Sendable {
    public typealias _Body = Never
    public init() {}
}

@available(SwiftUI_v2_0, *)
extension WindowStyle where Self == DefaultWindowStyle {
    public static var automatic: DefaultWindowStyle { .init() }
}

@available(SwiftUI_v2_0, *)
extension WindowStyle where Self == HiddenTitleBarWindowStyle {
    public static var hiddenTitleBar: HiddenTitleBarWindowStyle { .init() }
}

// MARK: - WindowLevel and WindowInteractionBehavior

@available(SwiftUI_v6_0, *)
public struct WindowLevel: Sendable, Hashable {
    enum Role: Sendable, Hashable {
        case automatic, desktop, floating, normal
    }

    var role: Role

    public static var automatic: WindowLevel { WindowLevel(role: .automatic) }
    public static var desktop: WindowLevel { WindowLevel(role: .desktop) }
    public static var floating: WindowLevel { WindowLevel(role: .floating) }
    public static var normal: WindowLevel { WindowLevel(role: .normal) }
}

@available(SwiftUI_v6_0, *)
public struct WindowInteractionBehavior: Sendable {
    enum Role: Sendable {
        case automatic, enabled, disabled
    }

    var role: Role

    public static let automatic = WindowInteractionBehavior(role: .automatic)
    public static let enabled = WindowInteractionBehavior(role: .enabled)
    public static let disabled = WindowInteractionBehavior(role: .disabled)
}

// MARK: - Scene modifiers

@available(SwiftUI_v2_0, *)
extension Scene {
    nonisolated public func windowToolbarStyle<S>(_ style: S) -> some Scene where S: WindowToolbarStyle {
        let role = style as? any WindowToolbarStyleRole
        return modifier(SceneItemModifier(change: SceneItemChange(toolbarStyle: role?.toolbarStyle, showsTitle: role?.showsTitle)))
    }

    nonisolated public func windowStyle<S>(_ style: S) -> some Scene where S: WindowStyle {
        modifier(SceneItemModifier(change: SceneItemChange(hidesTitleBar: style is HiddenTitleBarWindowStyle)))
    }

    nonisolated public func windowLevel(_ level: WindowLevel) -> some Scene {
        modifier(SceneItemModifier(change: SceneItemChange(level: level.role)))
    }

    nonisolated public func windowBackgroundDragBehavior(_ behavior: WindowInteractionBehavior) -> some Scene {
        modifier(SceneItemModifier(change: SceneItemChange(dragsByBackground: behavior.role == .enabled)))
    }

    nonisolated public func commandsRemoved() -> some Scene {
        modifier(SceneItemModifier(change: SceneItemChange(removesCommands: true)))
    }
}

extension SceneItemChange {
    /// The part of a change that the window gets when it is loaded.
    func apply(to window: NSWindow) {
        if let toolbarStyle { window.toolbarStyle = toolbarStyle }
        if showsTitle == false || hidesTitleBar == true { window.titleVisibility = .hidden }
        if hidesTitleBar == true {
            window.styleMask.insert(.fullSizeContentView)
            window.titlebarAppearsTransparent = true
        }
        switch level {
        // Apple's floating windows are on the utility window level
        case .floating: window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.utilityWindow)))
        case .desktop: window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)))
        default: break
        }
        if let dragsByBackground { window.isMovableByWindowBackground = dragsByBackground }
    }
}
#endif
