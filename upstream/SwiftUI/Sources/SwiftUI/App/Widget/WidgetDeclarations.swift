//
//  WidgetDeclarations.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).  The widget declarations that Shortcuts' frameworks use.  They only link:
//  pearOS has no widget host, so nothing asks a widget for its configuration.

@_spi(ForSwiftUIOnly)
public import SwiftUICore

public struct _WidgetInputs {}

public struct _WidgetOutputs {}

@available(SwiftUI_v2_0, *)
@MainActor
@preconcurrency
public protocol WidgetConfiguration {
    associatedtype Body: WidgetConfiguration
    @MainActor @preconcurrency var body: Self.Body { get }
    nonisolated static func _makeWidgetConfiguration(widget: _GraphValue<Self>, inputs: _WidgetInputs) -> _WidgetOutputs
}

@available(SwiftUI_v2_0, *)
extension WidgetConfiguration {
    nonisolated public static func _makeWidgetConfiguration(
        widget: _GraphValue<Self>,
        inputs: _WidgetInputs
    ) -> _WidgetOutputs {
        _WidgetOutputs()
    }
}

@available(SwiftUI_v2_0, *)
extension Never: WidgetConfiguration {}

@available(SwiftUI_v2_0, *)
@frozen
public struct EmptyWidgetConfiguration: WidgetConfiguration {
    @inlinable
    public init() {}

    public var body: Never { fatalError("EmptyWidgetConfiguration has no body") }
}

@available(SwiftUI_v2_0, *)
@MainActor
@preconcurrency
public protocol Widget {
    associatedtype Body: WidgetConfiguration
    @MainActor @preconcurrency init()
    @MainActor @preconcurrency var body: Self.Body { get }
}

@available(SwiftUI_v2_0, *)
@resultBuilder
public struct WidgetBundleBuilder {
    public static func buildExpression<Content>(_ content: Content) -> Content where Content: Widget {
        content
    }

    public static func buildBlock<Content>(_ content: Content) -> some Widget where Content: Widget {
        content
    }

    public static func buildBlock<each Content>(_ content: repeat each Content) -> some Widget
    where repeat each Content: Widget {
        TupleWidget((repeat each content))
    }
}

@available(SwiftUI_v2_0, *)
@MainActor
@preconcurrency
public protocol WidgetBundle {
    associatedtype Body: Widget
    @MainActor @preconcurrency init()
    @WidgetBundleBuilder @MainActor @preconcurrency var body: Self.Body { get }
}

@usableFromInline
struct TupleWidget<T>: Widget {
    var value: T?

    @usableFromInline
    init() {}

    @usableFromInline
    init(_ value: T) {
        self.value = value
    }

    @usableFromInline
    var body: some WidgetConfiguration { EmptyWidgetConfiguration() }
}

@available(SwiftUI_v6_0, *)
@MainActor
@preconcurrency
public protocol ControlWidgetConfiguration {
    associatedtype Body: ControlWidgetConfiguration
    @MainActor @preconcurrency var body: Self.Body { get }
}

@available(SwiftUI_v6_0, *)
extension Never: ControlWidgetConfiguration {}

@available(SwiftUI_v6_0, *)
@frozen
public struct EmptyControlWidgetConfiguration: ControlWidgetConfiguration {
    @inlinable
    public init() {}

    public var body: Never { fatalError("EmptyControlWidgetConfiguration has no body") }
}

@available(SwiftUI_v6_0, *)
@MainActor
@preconcurrency
public protocol ControlWidget {
    associatedtype Body: ControlWidgetConfiguration
    @MainActor @preconcurrency init()
    @MainActor @preconcurrency var body: Self.Body { get }
}

@available(SwiftUI_v6_0, *)
public struct _ControlWidgetAdaptor<Base>: Widget where Base: ControlWidget {
    var base: Base?

    public init() {}

    public init(_ base: Base) {
        self.base = base
    }

    public var body: some WidgetConfiguration { EmptyWidgetConfiguration() }
}
