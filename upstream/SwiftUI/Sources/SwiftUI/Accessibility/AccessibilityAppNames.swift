//
//  AccessibilityAppNames.swift
//  SwiftUI
//
//  pearOS (BSD-2-Clause). Accessibility names that Apple's VoiceOver Utility imports.

#if os(macOS)
public import AppKit
public import SwiftUICore

@available(SwiftUI_v5_0, *)
extension View {
    /// A label made from views; `content` gets the view itself.
    nonisolated public func accessibilityLabel<V>(
        @ViewBuilder content: (PlaceholderContentView<Self>) -> V
    ) -> some View where V: View {
        accessibilityLabel(.assign, label: { content(PlaceholderContentView<Self>()) })
    }
}

@available(SwiftUI_v4_0, *)
extension View {
    nonisolated public func accessibilityRole(
        _ role: NSAccessibility.Role
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        accessibility().update(AccessibilityProperties.RoleKey.self, replacing: role)
    }
}

extension ModifiedContent where Modifier == AccessibilityAttachmentModifier {
    /// Present so that a program loads; ours has no VoiceOver that would act on it.
    nonisolated public func accessibilityAutoInteractable(_ value: Bool) -> ModifiedContent<Content, Modifier> {
        self
    }
}
#endif
