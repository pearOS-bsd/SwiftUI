//
//  HoverRegionModifier.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).  `View.onHover(perform:)`: the pointer is followed with an AppKit tracking area
//  behind the view.

#if os(macOS)
import AppKit
#endif
@_spi(ForSwiftUIOnly)
public import SwiftUICore

/// Reports when the pointer enters and leaves the frame of a view.
@available(SwiftUI_v1_0, *)
@frozen
public struct _HoverRegionModifier: ViewModifier {
    public let callback: (Bool) -> Void

    @inlinable
    public init(_ callback: @escaping (Bool) -> Void) {
        self.callback = callback
    }

    public func body(content: Content) -> some View {
        #if os(macOS)
        content.background(HoverRegion(callback: callback))
        #else
        content
        #endif
    }
}

@available(*, unavailable)
extension _HoverRegionModifier: Sendable {}

@available(SwiftUI_v1_0, *)
extension View {
    /// Adds an action to perform when the user moves the pointer over or away from the view's frame.
    @_alwaysEmitIntoClient
    nonisolated public func onHover(perform action: @escaping (Bool) -> Void) -> some View {
        modifier(_HoverRegionModifier(action))
    }
}

// MARK: - Continuous hover

/// Where the pointer is over a view.
@available(SwiftUI_v4_0, *)
@frozen
public enum HoverPhase: Equatable {
    case active(CGPoint)
    case ended
}

@available(SwiftUI_v5_0, *)
extension View {
    /// Adds an action to perform when the pointer moves over the view or leaves it.
    nonisolated public func onContinuousHover(
        coordinateSpace: some CoordinateSpaceProtocol = .local,
        perform action: @escaping (HoverPhase) -> Void
    ) -> some View {
        modifier(ContinuousHoverModifier(space: coordinateSpace.coordinateSpace, action: action))
    }
}

private struct ContinuousHoverModifier: ViewModifier {
    var space: CoordinateSpace
    var action: (HoverPhase) -> Void

    func body(content: Content) -> some View {
        #if os(macOS)
        content.background(ContinuousHoverRegion(space: space, action: action))
        #else
        content
        #endif
    }
}

#if os(macOS)

private struct ContinuousHoverRegion: NSViewRepresentable {
    var space: CoordinateSpace
    var action: (HoverPhase) -> Void

    func makeNSView(context: Context) -> HoverRegionView {
        HoverRegionView()
    }

    func updateNSView(_ view: HoverRegionView, context: Context) {
        let space = space
        let action = action
        view.moved = { [weak view] event in
            guard let view else { return }
            var point = view.convert(event.locationInWindow, from: nil)
            if !view.isFlipped {
                point.y = view.bounds.height - point.y
            }
            // .global: from the top left corner of the window's content.  Named spaces are not resolved.
            if space == .global, let content = view.window?.contentView {
                point = content.convert(event.locationInWindow, from: nil)
                if !content.isFlipped {
                    point.y = content.bounds.height - point.y
                }
            }
            action(.active(point))
        }
        view.callback = { inside in
            if !inside { action(.ended) }
        }
    }

    static func dismantleNSView(_ view: HoverRegionView, coordinator: Void) {
        view.report(false)
    }
}

private struct HoverRegion: NSViewRepresentable {
    var callback: (Bool) -> Void

    func makeNSView(context: Context) -> HoverRegionView {
        HoverRegionView()
    }

    func updateNSView(_ view: HoverRegionView, context: Context) {
        view.callback = callback
    }

    static func dismantleNSView(_ view: HoverRegionView, coordinator: Void) {
        view.report(false)
    }
}

final class HoverRegionView: NSView {
    var callback: ((Bool) -> Void)?
    var moved: ((NSEvent) -> Void)?
    private var isInside = false

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(
            rect: .zero,
            options: [.mouseEnteredAndExited, .mouseMoved, .activeInActiveApp, .inVisibleRect],
            owner: self
        ))
    }

    func report(_ inside: Bool) {
        guard inside != isInside else { return }
        isInside = inside
        callback?(inside)
    }

    override func mouseEntered(with event: NSEvent) {
        report(true)
        moved?(event)
    }

    override func mouseMoved(with event: NSEvent) { moved?(event) }

    override func mouseExited(with event: NSEvent) { report(false) }
}

#endif
