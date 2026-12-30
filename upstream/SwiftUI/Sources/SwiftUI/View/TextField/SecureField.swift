//
//  SecureField.swift
//  SwiftUI
//
//  Written for pearOS from Apple's declarations: a TextField with `isSecure` set (the AppKit field is
//  NSSecureTextField, SystemTextFieldStyle_Mac.swift).

public import Foundation
@_spi(Private) public import SwiftUICore

/// A control into which people securely enter private text.
public struct SecureField<Label>: View where Label: View {
    var field: TextField<Label>

    @MainActor
    @preconcurrency
    public var body: some View {
        field
    }
}

@available(*, unavailable)
extension SecureField: Sendable {}

extension SecureField {
    nonisolated public init(
        text: Binding<String>,
        prompt: Text? = nil,
        @ViewBuilder label: () -> Label
    ) {
        field = TextField(
            initialState: TextFieldState(text: text),
            text: text,
            isSecure: true,
            prompt: prompt,
            label: label
        )
    }
}

extension SecureField where Label == Text {
    nonisolated public init(_ titleKey: LocalizedStringKey, text: Binding<String>, prompt: Text?) {
        self.init(text: text, prompt: prompt) { Text(titleKey) }
    }

    @_disfavoredOverload
    nonisolated public init<S>(_ title: S, text: Binding<String>, prompt: Text?) where S: StringProtocol {
        self.init(text: text, prompt: prompt) { Text(title) }
    }

    nonisolated public init(_ titleKey: LocalizedStringKey, text: Binding<String>) {
        self.init(titleKey, text: text, onCommit: {})
    }

    @_disfavoredOverload
    nonisolated public init<S>(_ title: S, text: Binding<String>) where S: StringProtocol {
        self.init(title, text: text, onCommit: {})
    }

    nonisolated public init(_ titleKey: LocalizedStringKey, text: Binding<String>, onCommit: @escaping () -> Void) {
        field = TextField(
            initialState: TextFieldState(
                text: text,
                deprecatedActions: .init(editingChanged: { _ in }, commit: onCommit)
            ),
            text: text,
            isSecure: true,
            label: { Text(titleKey) }
        )
    }

    @_disfavoredOverload
    nonisolated public init<S>(_ title: S, text: Binding<String>, onCommit: @escaping () -> Void) where S: StringProtocol {
        field = TextField(
            initialState: TextFieldState(
                text: text,
                deprecatedActions: .init(editingChanged: { _ in }, commit: onCommit)
            ),
            text: text,
            isSecure: true,
            label: { Text(title) }
        )
    }
}
