//
//  SwipeActions.swift
//  SwiftUI
//
//  Added for pearOS (BSD-2-Clause): the actions that a horizontal two finger swipe over a row uncovers.  A swipe
//  across the whole row does not run the first action.

#if os(macOS)
import AppKit
public import Foundation
public import SwiftUICore

@available(SwiftUI_v3_0, *)
extension View {
    nonisolated public func swipeActions<T>(edge: HorizontalEdge = .trailing, allowsFullSwipe: Bool = true, @ViewBuilder content: () -> T) -> some View where T: View {
        modifier(SwipeActionsModifier(edge: edge, actions: content()))
    }
}

private struct SwipeActionsModifier<Actions: View>: ViewModifier {
    var edge: HorizontalEdge
    var actions: Actions
    @State private var offset: CGFloat = 0
    @State private var width: CGFloat = 0

    func body(content: Content) -> some View {
        // how far the row is moved, positive towards the trailing edge
        let sign: CGFloat = edge == .leading ? 1 : -1
        content
            .offset(x: offset * sign)
            .background(alignment: edge == .leading ? .leading : .trailing) {
                if offset > 0 {
                    HStack(spacing: 2) { actions }
                        .fixedSize(horizontal: true, vertical: false)
                        .background(GeometryReader { proxy in
                            Color.clear.onAppear { width = proxy.size.width }
                        })
                        .simultaneousGesture(TapGesture().onEnded { offset = 0 })
                }
            }
            .background(SwipeReader { delta, ended in
                let limit = width > 0 ? width : 80
                if ended {
                    offset = offset > limit / 2 ? limit : 0
                    return
                }
                offset = max(0, min(limit, offset + delta * sign))
            })
    }
}

/// Reports the horizontal scrolling over the view.
private struct SwipeReader: NSViewRepresentable {
    var swiped: (CGFloat, Bool) -> Void

    final class Reader: NSView {
        var swiped: ((CGFloat, Bool) -> Void)?
        private var monitor: Any?
        private var tracking = false

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if let monitor {
                NSEvent.removeMonitor(monitor)
                self.monitor = nil
            }
            guard window != nil else { return }
            monitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
                guard let self, self.handle(event) else { return event }
                return nil
            }
        }

        private func handle(_ event: NSEvent) -> Bool {
            guard event.window === window else { return false }
            if event.phase == .ended || event.phase == .cancelled {
                guard tracking else { return false }
                tracking = false
                swiped?(0, true)
                return true
            }
            if !tracking {
                guard abs(event.scrollingDeltaX) > abs(event.scrollingDeltaY),
                      bounds.contains(convert(event.locationInWindow, from: nil)) else { return false }
                tracking = true
            }
            swiped?(event.scrollingDeltaX, event.phase == [] && event.momentumPhase == [])
            return true
        }
    }

    func makeNSView(context: Context) -> Reader { Reader() }

    func updateNSView(_ view: Reader, context: Context) {
        view.swiped = swiped
    }
}
#endif
