//
//  DesignLibraryViews.swift
//  SwiftUICore
//
//  Views and modifiers the `body` types of DesignLibrary's controls name. The
//  generic requirements are those of Apple's descriptors.

public import Foundation

// MARK: - ShapeStyle.mix

private struct MixedShapeStyle<First: ShapeStyle, Second: ShapeStyle>: ShapeStyle {
    var first: First
    var second: Second
    var fraction: Double

    func resolve(in environment: EnvironmentValues) -> Color {
        let lhs = first.fallbackColor(in: environment) ?? .clear
        let rhs = second.fallbackColor(in: environment) ?? .clear
        return lhs.mix(with: rhs, by: fraction)
    }
}

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
extension ShapeStyle {
    /// This style mixed with `other`; both mix as the colors they fall back to.
    public func mix<Other>(_ other: Other, by fraction: Double) -> some ShapeStyle where Other: ShapeStyle {
        MixedShapeStyle(first: self, second: other, fraction: fraction)
    }
}

// MARK: - Shape.size

private struct SizedShape<Base: Shape>: Shape {
    var base: Base
    var size: CGSize
    var anchor: UnitPoint

    nonisolated func path(in rect: CGRect) -> Path {
        base.path(in: CGRect(
            x: rect.minX + (rect.width - size.width) * anchor.x,
            y: rect.minY + (rect.height - size.height) * anchor.y,
            width: size.width,
            height: size.height
        ))
    }
}

@available(SwiftUI_v1_0, *)
extension Shape {
    nonisolated public func size(_ size: CGSize) -> some Shape {
        SizedShape(base: self, size: size, anchor: .topLeading)
    }

    nonisolated public func size(width: CGFloat, height: CGFloat) -> some Shape {
        SizedShape(base: self, size: CGSize(width: width, height: height), anchor: .topLeading)
    }

    nonisolated public func size(_ size: CGSize, anchor: UnitPoint) -> some Shape {
        SizedShape(base: self, size: size, anchor: anchor)
    }

    nonisolated public func size(width: CGFloat, height: CGFloat, anchor: UnitPoint) -> some Shape {
        SizedShape(base: self, size: CGSize(width: width, height: height), anchor: anchor)
    }
}

// MARK: - _ShapeSubtraction

/// The area of `lhs` that `rhs` does not cover.
@_spi(ForSwiftUIOnly)
@available(SwiftUI_v5_0, *)
public struct _ShapeSubtraction<LHS, RHS>: Shape where LHS: Shape, RHS: Shape {
    public var lhs: LHS
    public var rhs: RHS
    public var eoFill: Bool

    public init(lhs: LHS, rhs: RHS, eoFill: Bool = false) {
        self.lhs = lhs
        self.rhs = rhs
        self.eoFill = eoFill
    }

    nonisolated public func path(in rect: CGRect) -> Path {
        lhs.path(in: rect).subtracting(rhs.path(in: rect), eoFill: eoFill)
    }

    public var animatableData: AnimatablePair<LHS.AnimatableData, RHS.AnimatableData> {
        get { AnimatablePair(lhs.animatableData, rhs.animatableData) }
        set {
            lhs.animatableData = newValue.first
            rhs.animatableData = newValue.second
        }
    }
}

// MARK: - _BackdropEffect

/// Draws `backdrop` behind the view. Ours does not capture what is behind the
/// window's content, so the placeholder in the backdrop draws nothing.
@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
public struct _BackdropEffect<Backdrop>: ViewModifier where Backdrop: View {
    public var backdrop: Backdrop

    public init(backdrop: Backdrop) {
        self.backdrop = backdrop
    }

    public func body(content: Content) -> some View {
        content.background(backdrop)
    }
}

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
public struct _BackdropEffectPlaceholder: View {
    public init() {}

    public var body: some View {
        Color.clear
    }
}

// MARK: - _layoutOnly

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
extension View {
    /// The view takes its place in layout and draws nothing.
    nonisolated public func _layoutOnly() -> some View {
        opacity(0)
    }
}

// MARK: - _glassEffect

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
extension View {
    nonisolated public func _glassEffect<S>(_ glass: _Glass, in shape: S) -> some View where S: Shape {
        _glassEffect(glass, in: shape, isEnabled: true)
    }

    nonisolated public func _glassEffect<S>(_ glass: _Glass, in shape: S, isEnabled: Bool) -> some View where S: Shape {
        background {
            if isEnabled, glass.variant != .identity {
                shape.fill(glass.variant.explicitMaterial ?? (glass.variant == .clear ? .ultraThinMaterial : .regularMaterial))
                if let tint = glass.tintColor {
                    shape.fill(tint.opacity(0.5))
                }
            }
        }
    }
}
