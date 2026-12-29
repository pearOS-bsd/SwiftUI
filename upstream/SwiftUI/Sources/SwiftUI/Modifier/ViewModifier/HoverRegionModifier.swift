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

#if os(macOS)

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
    private var isInside = false

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(
            rect: .zero,
            options: [.mouseEnteredAndExited, .activeInActiveApp, .inVisibleRect],
            owner: self
        ))
    }

    func report(_ inside: Bool) {
        guard inside != isInside else { return }
        isInside = inside
        callback?(inside)
    }

    override func mouseEntered(with event: NSEvent) { report(true) }

    override func mouseExited(with event: NSEvent) { report(false) }
}

#endif
