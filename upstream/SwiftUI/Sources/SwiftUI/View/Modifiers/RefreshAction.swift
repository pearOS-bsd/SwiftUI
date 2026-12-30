//
//  RefreshAction.swift
//  SwiftUI
//
//  Written for pearOS from Apple's declarations.  As on macOS, no control shows a refresh gesture: the modifier only
//  makes the action available in the environment.

public import SwiftUICore

/// An action that initiates a refresh operation.
public struct RefreshAction: Sendable {
    let action: @Sendable () async -> Void

    public func callAsFunction() async {
        await action()
    }
}

private struct RefreshActionKey: EnvironmentKey {
    static var defaultValue: RefreshAction? { nil }
}

extension EnvironmentValues {
    /// A refresh action stored in a view's environment.
    public var refresh: RefreshAction? {
        self[RefreshActionKey.self]
    }
}

extension View {
    /// Marks this view as refreshable.
    nonisolated public func refreshable(action: @escaping @Sendable () async -> Void) -> some View {
        transformEnvironment(\.self) { environment in
            environment[RefreshActionKey.self] = RefreshAction(action: action)
        }
    }
}
