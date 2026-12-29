//
//  ScrollWheel.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).

#if os(macOS)
import AppKit
#endif
@_spi(ForSwiftUIOnly)
import Foundation
import SwiftUICore

#if os(macOS)

/// Reports the scroll wheel movement over its frame.  It never takes clicks.
struct ScrollWheelReader: NSViewRepresentable {
    /// Returns true when the movement was used.
    var onScroll: (CGSize) -> Bool

    func makeNSView(context: Context) -> ScrollWheelView {
        ScrollWheelView()
    }

    func updateNSView(_ view: ScrollWheelView, context: Context) {
        view.onScroll = onScroll
    }
}

final class ScrollWheelView: NSView {
    var onScroll: ((CGSize) -> Bool)?

    private struct Entry {
        weak var view: ScrollWheelView?
    }

    @MainActor private static var entries: [Entry] = []
    @MainActor private static var monitor: Any?

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        Self.entries.removeAll { $0.view == nil || $0.view === self }
        guard window != nil else { return }
        Self.entries.append(Entry(view: self))
        if Self.monitor == nil {
            Self.monitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { event in
                MainActor.assumeIsolated { Self.dispatch(event) } ? nil : event
            }
        }
    }

    /// The smallest scroll view under the pointer is asked first, so that nested views scroll inside out.
    @MainActor private static func dispatch(_ event: NSEvent) -> Bool {
        let under = entries.compactMap(\.view).filter { view in
            view.window === event.window && view.bounds.contains(view.convert(event.locationInWindow, from: nil))
        }.sorted { $0.bounds.width * $0.bounds.height < $1.bounds.width * $1.bounds.height }
        // A wheel without precise deltas counts in lines.
        let step: CGFloat = event.hasPreciseScrollingDeltas ? 1 : 10
        let delta = CGSize(width: event.scrollingDeltaX * step, height: event.scrollingDeltaY * step)
        return under.contains { $0.onScroll?(delta) == true }
    }
}

#else

struct ScrollWheelReader: View {
    var onScroll: (CGSize) -> Bool

    var body: some View { Color.clear }
}

#endif
