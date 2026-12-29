//
//  SmallModifiers.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).  Modifiers Mac applications import that need little code.

#if os(macOS)

import Foundation
@_spi(ForSwiftUIOnly)
public import SwiftUICore

// MARK: - scrollContentBackground(_: ShapeStyle?)

@available(SwiftUI_v4_0, *)
extension View {
    nonisolated public func scrollContentBackground<S>(_ style: S?) -> some View where S: ShapeStyle {
        transformEnvironment(\.scrollContentBackgroundVisibility) { value in
            if style != nil { value = .hidden }
        }
        .background {
            if let style {
                Rectangle().fill(style)
            }
        }
    }

    /// Private hint of Apple's about how a list is navigated: nothing to do for ours.
    nonisolated public func listHasStackBehavior() -> some View {
        self
    }
}

// MARK: - HorizontalAlignment.listRowSeparatorLeading

private enum ListRowSeparatorLeadingAlignment: AlignmentID {
    static func defaultValue(in context: ViewDimensions) -> CGFloat {
        context[.leading]
    }
}

@available(SwiftUI_v4_0, *)
extension HorizontalAlignment {
    public static let listRowSeparatorLeading = HorizontalAlignment(ListRowSeparatorLeadingAlignment.self)
}

// MARK: - accessibilityIgnoresInvertColors

// pearOS has no colour inversion, so there is nothing to keep from being inverted.
@available(SwiftUI_v2_0, *)
@frozen
public struct _AccessibilityIgnoresInvertColorsViewModifier: ViewModifier {
    public var active: Bool

    @inlinable
    public init(active: Bool) {
        self.active = active
    }

    public func body(content: Content) -> some View {
        content
    }
}

@available(*, unavailable)
extension _AccessibilityIgnoresInvertColorsViewModifier: Sendable {}

@available(SwiftUI_v2_0, *)
extension View {
    @_alwaysEmitIntoClient
    nonisolated public func accessibilityIgnoresInvertColors(_ active: Bool = true) -> some View {
        modifier(_AccessibilityIgnoresInvertColorsViewModifier(active: active))
    }
}

#endif
