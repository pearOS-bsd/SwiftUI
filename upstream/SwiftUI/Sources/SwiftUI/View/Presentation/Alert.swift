//
//  Alert.swift
//  SwiftUI
//
//  Added for pearOS (BSD-2-Clause): the Alert value of the first SwiftUI releases, presented as the alerts with
//  actions are.

public import Foundation
public import SwiftUICore

// MARK: - Alert

/// A representation of an alert presentation.
@available(SwiftUI_v1_0, *)
public struct Alert {
    var title: Text
    var message: Text?
    var buttons: [Alert.Button]

    public init(title: Text, message: Text? = nil, dismissButton: Alert.Button? = nil) {
        self.title = title
        self.message = message
        buttons = dismissButton.map { [$0] } ?? []
    }

    public init(title: Text, message: Text? = nil, primaryButton: Alert.Button, secondaryButton: Alert.Button) {
        self.title = title
        self.message = message
        buttons = [primaryButton, secondaryButton]
    }

    /// A button representing an operation of an alert presentation.
    public struct Button {
        var label: Text
        var role: ButtonRole?
        var action: (() -> Void)?

        public static func `default`(_ label: Text, action: (() -> Void)? = {}) -> Alert.Button {
            Alert.Button(label: label, role: nil, action: action)
        }

        public static func cancel(_ label: Text, action: (() -> Void)? = {}) -> Alert.Button {
            Alert.Button(label: label, role: .cancel, action: action)
        }

        public static func cancel(_ action: (() -> Void)? = {}) -> Alert.Button {
            Alert.Button(label: Text("Cancel"), role: .cancel, action: action)
        }

        public static func destructive(_ label: Text, action: (() -> Void)? = {}) -> Alert.Button {
            Alert.Button(label: label, role: .destructive, action: action)
        }
    }
}

@available(*, unavailable)
extension Alert: Sendable {}

@available(*, unavailable)
extension Alert.Button: Sendable {}

private struct AlertActions: View {
    var buttons: [Alert.Button]

    var body: some View {
        ForEach(buttons.indices, id: \.self) { index in
            SwiftUI.Button(role: buttons[index].role) {
                buttons[index].action?()
            } label: {
                buttons[index].label
            }
        }
    }
}

// the alerts are presented with AppKit
#if os(macOS)
private struct AlertValueModifier: ViewModifier {
    var alert: Alert?
    var isPresented: Binding<Bool>

    func body(content: Content) -> some View {
        content.alert(
            alert?.title ?? Text(verbatim: ""),
            isPresented: isPresented,
            actions: { AlertActions(buttons: alert?.buttons ?? []) },
            message: { alert?.message }
        )
    }
}

@available(SwiftUI_v1_0, *)
extension View {
    nonisolated public func alert<Item>(item: Binding<Item?>, content: (Item) -> Alert) -> some View where Item: Identifiable {
        modifier(AlertValueModifier(
            alert: item.wrappedValue.map(content),
            isPresented: Binding(
                get: { item.wrappedValue != nil },
                set: { if !$0 { item.wrappedValue = nil } }
            )
        ))
    }

    nonisolated public func alert(isPresented: Binding<Bool>, content: () -> Alert) -> some View {
        modifier(AlertValueModifier(
            alert: isPresented.wrappedValue ? content() : nil,
            isPresented: isPresented
        ))
    }
}

// MARK: - Alerts for errors

private struct ErrorAlertModifier<E, Actions, Message>: ViewModifier where E: LocalizedError, Actions: View, Message: View {
    var isPresented: Binding<Bool>
    var error: E?
    var actions: (E) -> Actions
    var message: (E) -> Message

    func body(content: Content) -> some View {
        // No error, no alert, whatever the binding says.
        content.alert(
            Text(verbatim: error?.errorDescription ?? ""),
            isPresented: Binding(
                get: { error != nil && isPresented.wrappedValue },
                set: { isPresented.wrappedValue = $0 }
            ),
            actions: {
                if let error {
                    actions(error)
                }
            },
            message: {
                if let error {
                    message(error)
                }
            }
        )
    }
}

@available(SwiftUI_v3_0, *)
extension View {
    nonisolated public func alert<E, A>(
        isPresented: Binding<Bool>,
        error: E?,
        @ViewBuilder actions: () -> A
    ) -> some View where E: LocalizedError, A: View {
        let actions = actions()
        return modifier(ErrorAlertModifier(
            isPresented: isPresented,
            error: error,
            actions: { _ in actions },
            message: { error in error.recoverySuggestion.map { Text(verbatim: $0) } }
        ))
    }

    nonisolated public func alert<E, A, M>(
        isPresented: Binding<Bool>,
        error: E?,
        @ViewBuilder actions: (E) -> A,
        @ViewBuilder message: (E) -> M
    ) -> some View where E: LocalizedError, A: View, M: View {
        let shownActions = error.map(actions)
        let shownMessage = error.map(message)
        return modifier(ErrorAlertModifier(
            isPresented: isPresented,
            error: error,
            actions: { _ in shownActions },
            message: { _ in shownMessage }
        ))
    }
}
#endif
