//
//  ScrollEnvironment.swift
//  SwiftUI
//
//  Written for pearOS from Apple's declarations: the scroll keys of the environment that programs read.
//  Bounce and keyboard dismissal are stored only, as macOS scroll views have neither.

public import SwiftUICore

public struct ScrollBounceBehavior: Sendable {
    enum Role: Sendable {
        case automatic, always, basedOnSize
    }

    var role: Role

    public static var automatic: ScrollBounceBehavior { .init(role: .automatic) }
    public static var always: ScrollBounceBehavior { .init(role: .always) }
    public static var basedOnSize: ScrollBounceBehavior { .init(role: .basedOnSize) }
}

public struct ScrollDismissesKeyboardMode: Sendable {
    enum Role: Sendable {
        case automatic, immediately, interactively, never
    }

    var role: Role

    public static var automatic: ScrollDismissesKeyboardMode { .init(role: .automatic) }
    public static var immediately: ScrollDismissesKeyboardMode { .init(role: .immediately) }
    public static var interactively: ScrollDismissesKeyboardMode { .init(role: .interactively) }
    public static var never: ScrollDismissesKeyboardMode { .init(role: .never) }
}

private struct ScrollBounceKey: EnvironmentKey {
    static var defaultValue: (vertical: ScrollBounceBehavior, horizontal: ScrollBounceBehavior) {
        (.automatic, .automatic)
    }
}

private struct ScrollDismissesKeyboardKey: EnvironmentKey {
    static var defaultValue: ScrollDismissesKeyboardMode { .automatic }
}

extension EnvironmentValues {
    public var isScrollEnabled: Bool {
        get { !isScrollDisabled }
        set { isScrollDisabled = !newValue }
    }

    public var verticalScrollIndicatorVisibility: ScrollIndicatorVisibility {
        get { scrollIndicatorVisibility.vertical }
        set { scrollIndicatorVisibility.vertical = newValue }
    }

    public var horizontalScrollIndicatorVisibility: ScrollIndicatorVisibility {
        get { scrollIndicatorVisibility.horizontal }
        set { scrollIndicatorVisibility.horizontal = newValue }
    }

    public var verticalScrollBounceBehavior: ScrollBounceBehavior {
        get { self[ScrollBounceKey.self].vertical }
        set { self[ScrollBounceKey.self].vertical = newValue }
    }

    public var horizontalScrollBounceBehavior: ScrollBounceBehavior {
        get { self[ScrollBounceKey.self].horizontal }
        set { self[ScrollBounceKey.self].horizontal = newValue }
    }

    public var scrollDismissesKeyboardMode: ScrollDismissesKeyboardMode {
        get { self[ScrollDismissesKeyboardKey.self] }
        set { self[ScrollDismissesKeyboardKey.self] = newValue }
    }
}

extension View {
    nonisolated public func scrollBounceBehavior(_ behavior: ScrollBounceBehavior, axes: Axis.Set = [.vertical]) -> some View {
        transformEnvironment(\.self) { environment in
            if axes.contains(.vertical) { environment.verticalScrollBounceBehavior = behavior }
            if axes.contains(.horizontal) { environment.horizontalScrollBounceBehavior = behavior }
        }
    }

    nonisolated public func scrollDismissesKeyboard(_ mode: ScrollDismissesKeyboardMode) -> some View {
        environment(\.scrollDismissesKeyboardMode, mode)
    }
}

// MARK: - Scenes

private struct SupportsMultipleWindowsKey: EnvironmentKey {
    static var defaultValue: Bool { false }
}

extension EnvironmentValues {
    /// False in a hosting view; a scene that can open several windows sets it.
    public internal(set) var supportsMultipleWindows: Bool {
        get { self[SupportsMultipleWindowsKey.self] }
        set { self[SupportsMultipleWindowsKey.self] = newValue }
    }
}
