//
//  WindowPlacement.swift
//  SwiftUI
//
//  Added for pearOS (BSD-2-Clause): where a new window is put, window restoration and the identifier of a window.

#if os(macOS)
import AppKit
public import Foundation
public import SwiftUICore

@available(SwiftUI_v6_0, *)
public struct WindowPlacement: Equatable {
    var position: CGPoint?
    var size: CGSize?

    public init(_ position: CGPoint? = nil, size: CGSize? = nil) {
        self.position = position
        self.size = size
    }
}

@available(*, unavailable)
extension WindowPlacement: Sendable {}

/// The content of the window, to measure.
@available(SwiftUI_v6_0, *)
public struct WindowLayoutRoot {
    var measure: (ProposedViewSize) -> CGSize

    public func sizeThatFits(_ proposal: ProposedViewSize) -> CGSize {
        measure(proposal)
    }
}

@available(*, unavailable)
extension WindowLayoutRoot: Sendable {}

/// A screen, with the origin at its top left corner.
@available(SwiftUI_v6_0, *)
public struct DisplayProxy: Equatable, Sendable {
    public let bounds: CGRect
    public let safeAreaInsets: EdgeInsets
    public let visibleRect: CGRect
}

@available(SwiftUI_v6_0, *)
public struct WindowPlacementContext: Sendable {
    public var defaultDisplay: DisplayProxy
}

struct WindowPlacementProvider: Equatable {
    var id = UUID()
    var make: (WindowLayoutRoot, WindowPlacementContext) -> WindowPlacement

    static func == (lhs: WindowPlacementProvider, rhs: WindowPlacementProvider) -> Bool {
        lhs.id == rhs.id
    }
}

@available(SwiftUI_v6_0, *)
extension Scene {
    nonisolated public func defaultWindowPlacement(
        _ makePlacement: @escaping (_ content: WindowLayoutRoot, _ context: WindowPlacementContext) -> WindowPlacement
    ) -> some Scene {
        modifier(SceneItemModifier(change: SceneItemChange(placement: WindowPlacementProvider(make: makePlacement))))
    }
}

@available(SwiftUI_v6_0, *)
public struct SceneRestorationBehavior: Sendable {
    var restores: Bool

    public static let automatic = SceneRestorationBehavior(restores: true)
    public static let disabled = SceneRestorationBehavior(restores: false)
}

@available(SwiftUI_v6_0, *)
extension Scene {
    nonisolated public func restorationBehavior(_ behavior: SceneRestorationBehavior) -> some Scene {
        modifier(SceneItemModifier(change: SceneItemChange(restorable: behavior.restores)))
    }

    nonisolated public func accessibilityIdentifier(_ identifier: String, isEnabled: Bool) -> some Scene {
        modifier(SceneItemModifier(change: SceneItemChange(accessibilityIdentifier: isEnabled ? identifier : nil)))
    }
}

// MARK: - windowShouldClose

/// What `windowShouldClose` of a scene gave; two are equal only if they are the same one.
final class WindowCloseProvider: Equatable {
    let shouldClose: () -> Bool

    init(_ shouldClose: @escaping () -> Bool) {
        self.shouldClose = shouldClose
    }

    static func == (lhs: WindowCloseProvider, rhs: WindowCloseProvider) -> Bool {
        lhs === rhs
    }
}

extension Scene {
    /// Asked when the user closes a window of the scene.
    nonisolated public func windowShouldClose(_ shouldClose: @escaping () -> Bool) -> some Scene {
        modifier(SceneItemModifier(change: SceneItemChange(shouldClose: WindowCloseProvider(shouldClose))))
    }
}

extension NSScreen {
    /// AppKit measures from the bottom left corner of the first screen, a placement from the top left one.
    var displayProxy: DisplayProxy {
        let top = NSScreen.screens.first?.frame.maxY ?? frame.maxY
        func flipped(_ rect: NSRect) -> CGRect {
            CGRect(x: rect.minX, y: top - rect.maxY, width: rect.width, height: rect.height)
        }
        return DisplayProxy(bounds: flipped(frame), safeAreaInsets: EdgeInsets(), visibleRect: flipped(visibleFrame))
    }
}
#endif
