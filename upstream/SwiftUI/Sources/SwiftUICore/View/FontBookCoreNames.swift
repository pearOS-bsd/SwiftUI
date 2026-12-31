//
//  FontBookCoreNames.swift
//  SwiftUICore
//
//  Written for pearOS (BSD-2-Clause).  Names that Apple's applications import.

public import Foundation
import OpenAttributeGraphShims

// MARK: - firstTextLineCenter

@available(SwiftUI_v5_0, *)
extension VerticalAlignment {
    public static let firstTextLineCenter = VerticalAlignment._firstTextLineCenter
}

// MARK: - RoundedRectangularShape

/// The corners of a rounded rectangular shape.
@available(SwiftUI_v6_0, *)
public struct RoundedRectangularShapeCorners: Hashable, Sendable {
    package var radius: CGFloat

    package init(radius: CGFloat) {
        self.radius = radius
    }
}

@available(SwiftUI_v6_0, *)
public protocol RoundedRectangularShape: InsettableShape {
    typealias Corners = RoundedRectangularShapeCorners

    func corners(in size: CGSize?) -> Corners?
}

@available(SwiftUI_v6_0, *)
extension Capsule: RoundedRectangularShape {
    public func corners(in size: CGSize?) -> RoundedRectangularShapeCorners? {
        size.map { RoundedRectangularShapeCorners(radius: min($0.width, $0.height) / 2) }
    }
}

@available(SwiftUI_v6_0, *)
extension Circle: RoundedRectangularShape {
    public func corners(in size: CGSize?) -> RoundedRectangularShapeCorners? {
        size.map { RoundedRectangularShapeCorners(radius: min($0.width, $0.height) / 2) }
    }
}

@available(SwiftUI_v6_0, *)
extension RoundedRectangle: RoundedRectangularShape {
    public func corners(in size: CGSize?) -> RoundedRectangularShapeCorners? {
        RoundedRectangularShapeCorners(radius: cornerSize.width)
    }
}

/// `RoundedRectangularShapeCorners` holds one radius here, so only equal
/// corners have an answer.
@available(SwiftUI_v6_0, *)
extension UnevenRoundedRectangle: RoundedRectangularShape {
    public func corners(in size: CGSize?) -> RoundedRectangularShapeCorners? {
        let radius = cornerRadii.topLeading
        guard cornerRadii.topTrailing == radius,
              cornerRadii.bottomLeading == radius,
              cornerRadii.bottomTrailing == radius
        else { return nil }
        return RoundedRectangularShapeCorners(radius: radius)
    }
}

@available(SwiftUI_v6_0, *)
extension View {
    nonisolated public func containerShape<S>(_ shape: S) -> some View where S: RoundedRectangularShape {
        modifier(_ContainerRoundedRectangularShapeModifier(shape: shape))
    }
}

@available(SwiftUI_v6_0, *)
public struct _ContainerRoundedRectangularShapeModifier<Shape>: ViewModifier where Shape: RoundedRectangularShape {
    public var shape: Shape

    public init(shape: Shape) {
        self.shape = shape
    }

    public func body(content: Content) -> some View {
        // `containerShape` here would pick the overload that builds this modifier.
        content._containerShape(shape)
    }
}

@available(*, unavailable)
extension _ContainerRoundedRectangularShapeModifier: Sendable {}

// MARK: - TextRenderer

/// A program's own drawing of a text.
@available(SwiftUI_v5_0, *)
public protocol TextRenderer: Animatable {
    func draw(layout: Text.Layout, in ctx: inout GraphicsContext)

    func sizeThatFits(proposal: ProposedViewSize, text: TextProxy) -> CGSize

    var displayPadding: EdgeInsets { get }
}

@available(SwiftUI_v5_0, *)
extension TextRenderer {
    public func sizeThatFits(proposal: ProposedViewSize, text: TextProxy) -> CGSize {
        text.sizeThatFits(proposal)
    }

    public var displayPadding: EdgeInsets {
        EdgeInsets()
    }
}

@available(SwiftUI_v5_0, *)
@frozen
public struct _TextRendererViewModifier<Renderer>: ViewModifier, MultiViewModifier, PrimitiveViewModifier where Renderer: TextRenderer {
    @usableFromInline
    var renderer: Renderer

    @_alwaysEmitIntoClient
    init(renderer: Renderer) {
        self.renderer = renderer
    }

    nonisolated public static func _makeView(
        modifier: _GraphValue<Self>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        var renderer = modifier[offset: { .of(&$0.renderer) }]
        Renderer._makeAnimatable(value: &renderer, inputs: inputs.base)
        var inputs = inputs
        inputs.textRenderer = WeakAttribute(Attribute(TextRendererRule(
            renderer: renderer.value,
            environment: inputs.environment
        )))
        return body(_Graph(), inputs)
    }

    public typealias Body = Never
}

@available(*, unavailable)
extension _TextRendererViewModifier: Sendable {}

@available(SwiftUI_v5_0, *)
extension View {
    @_alwaysEmitIntoClient
    nonisolated public func textRenderer<T>(_ renderer: T) -> some View where T: TextRenderer {
        modifier(_TextRendererViewModifier(renderer: renderer))
    }
}

private struct TextRendererRule<Renderer>: Rule, AsyncAttribute where Renderer: TextRenderer {
    @Attribute var renderer: Renderer
    @Attribute var environment: EnvironmentValues

    var value: TextRendererBoxBase {
        TextRendererBox(renderer: renderer, environment: environment)
    }
}

// MARK: - SymbolVariableValueMode

/// How a variable symbol shows its value.  Ours draws both as `color`.
@available(SwiftUI_v6_0, *)
public struct SymbolVariableValueMode: Equatable, Sendable {
    var draws: Bool

    public static let color = SymbolVariableValueMode(draws: false)
    public static let draw = SymbolVariableValueMode(draws: true)
}
