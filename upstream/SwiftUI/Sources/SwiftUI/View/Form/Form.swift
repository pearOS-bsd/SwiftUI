//
//  Form.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).  Public API as Apple's; the layout numbers were measured against
//  Apple's SwiftUI on macOS 26.7.2 (tests/probe-lists).

@_spi(ForSwiftUIOnly)
public import SwiftUICore

// MARK: - Form

/// A container for grouping controls used for data entry, such as in settings or inspectors.
@available(SwiftUI_v1_0, *)
public struct Form<Content>: View where Content: View {
    var content: Content

    /// Creates a form with the provided content.
    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    @MainActor
    @preconcurrency
    public var body: some View {
        ResolvedFormStyle(configuration: .init())
            .viewAlias(FormStyleConfiguration.Content.self) { content }
    }
}

@available(*, unavailable)
extension Form: Sendable {}

@available(SwiftUI_v4_0, *)
extension Form where Content == FormStyleConfiguration.Content {
    /// Creates a form based on a form style configuration.
    nonisolated public init(_ configuration: FormStyleConfiguration) {
        content = configuration.content
    }
}

// MARK: - FormStyle

/// The appearance and behavior of a form.
@available(SwiftUI_v4_0, *)
@MainActor
@preconcurrency
public protocol FormStyle {
    associatedtype Body: View

    @ViewBuilder
    @MainActor
    @preconcurrency
    func makeBody(configuration: Configuration) -> Body

    typealias Configuration = FormStyleConfiguration
}

/// The properties of a form instance.
@available(SwiftUI_v4_0, *)
public struct FormStyleConfiguration {
    /// A type-erased content of a form.
    public struct Content: ViewAlias {
        nonisolated init() {}
    }

    /// A view that is the content of the form.
    public let content: Content = .init()
}

@available(*, unavailable)
extension FormStyleConfiguration: Sendable {}

@available(*, unavailable)
extension FormStyleConfiguration.Content: Sendable {}

@available(SwiftUI_v4_0, *)
extension View {
    /// Sets the style for forms in a view hierarchy.
    nonisolated public func formStyle<S>(_ style: S) -> some View where S: FormStyle {
        modifier(FormStyleModifier(style: style))
    }
}

struct ResolvedFormStyle: StyleableView {
    var configuration: FormStyleConfiguration

    static var defaultStyleModifier: FormStyleModifier<AutomaticFormStyle> {
        .init(style: AutomaticFormStyle())
    }
}

struct FormStyleModifier<S>: StyleModifier where S: FormStyle {
    var style: S

    init(style: S) {
        self.style = style
    }

    func styleBody(configuration: FormStyleConfiguration) -> some View {
        style.makeBody(configuration: configuration)
    }
}

// MARK: - AutomaticFormStyle

/// The default form style: on macOS the columns style.
@available(SwiftUI_v4_0, *)
public struct AutomaticFormStyle: FormStyle {
    nonisolated public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        ColumnsFormStyle().makeBody(configuration: configuration)
    }
}

@available(SwiftUI_v4_0, *)
extension FormStyle where Self == AutomaticFormStyle {
    @MainActor
    @preconcurrency
    public static var automatic: AutomaticFormStyle { .init() }
}
