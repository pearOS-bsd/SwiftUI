//
//  BarsAndSheets.swift
//  SwiftUI
//
//  Added for pearOS (BSD-2-Clause): the bottom bar and sheets that cannot be resized.

#if os(macOS)
import AppKit
#endif
public import SwiftUICore

extension View {
    /// Content in a bar below the view.
    nonisolated public func bottomBar<V>(@ViewBuilder content: () -> V) -> some View where V: View {
        safeAreaInset(edge: .bottom, spacing: 0, content: content)
    }
}

#if os(macOS)
@available(SwiftUI_v5_0, *)
extension View {
    nonisolated public func interactiveResizeDisabled(_ disabled: Bool = true) -> some View {
        background(ResizeGuard(disabled: disabled))
    }
}

private struct ResizeGuard: NSViewRepresentable {
    var disabled: Bool

    final class GuardView: NSView {
        var disabled = false {
            didSet { apply() }
        }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            apply()
        }

        func apply() {
            guard let window else { return }
            if disabled {
                window.styleMask.remove(.resizable)
            } else {
                window.styleMask.insert(.resizable)
            }
        }
    }

    func makeNSView(context: Context) -> GuardView { GuardView() }

    func updateNSView(_ view: GuardView, context: Context) {
        view.disabled = disabled
    }
}
#endif
