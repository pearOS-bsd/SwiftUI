//
//  GlassEffect.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).  `View.glassEffect`: AppKit's NSGlassEffectView behind the view (macOS 26).  Only the
//  corner radius of the shape reaches it: capsule, circle and rounded rectangle; other shapes are square.

#if os(macOS)

import AppKit
@_spi(ForSwiftUIOnly)
public import SwiftUICore

@available(SwiftUI_v6_0, *)
public struct Glass: Equatable, Sendable {
    enum Variant: Equatable, Sendable {
        case regular, clear, identity
    }

    var variant: Variant
    var tintColor: Color?
    var isInteractive = false

    public static var regular: Glass { Glass(variant: .regular) }
    public static var clear: Glass { Glass(variant: .clear) }
    public static var identity: Glass { Glass(variant: .identity) }

    public func tint(_ color: Color?) -> Glass {
        var copy = self
        copy.tintColor = color
        return copy
    }

    public func interactive(_ isEnabled: Bool = true) -> Glass {
        var copy = self
        copy.isInteractive = isEnabled
        return copy
    }
}

@available(SwiftUI_v6_0, *)
public struct DefaultGlassEffectShape: Shape {
    public init() {}

    nonisolated public func path(in rect: CGRect) -> Path {
        Capsule().path(in: rect)
    }
}

@available(SwiftUI_v6_0, *)
extension View {
    nonisolated public func glassEffect(
        _ glass: Glass = .regular,
        in shape: some Shape = DefaultGlassEffectShape()
    ) -> some View {
        background {
            if glass.variant != .identity {
                GeometryReader { geometry in
                    GlassHost(glass: glass, radius: glassCornerRadius(of: shape, in: geometry.size))
                }
            }
        }
    }
}

// MARK: - GlassEffectContainer

/// Glass shapes that are near each other merge in Apple's; here each view draws its own glass.
@available(SwiftUI_v6_0, *)
public struct GlassEffectContainer<Content>: View where Content: View {
    var spacing: CGFloat?
    var content: Content

    public init(spacing: CGFloat? = nil, @ViewBuilder content: () -> Content) {
        self.spacing = spacing
        self.content = content()
    }

    public var body: some View {
        content
    }
}

// MARK: - GlassEffectTransition

/// How glass comes and goes.  Ours appears and disappears at once, which is what `identity` asks for.
@available(SwiftUI_v6_0, *)
public struct GlassEffectTransition: Sendable {
    enum Kind: Sendable {
        case matchedGeometry, materialize, identity
    }

    var kind: Kind

    public static var matchedGeometry: GlassEffectTransition { .init(kind: .matchedGeometry) }
    public static var materialize: GlassEffectTransition { .init(kind: .materialize) }
    public static var identity: GlassEffectTransition { .init(kind: .identity) }
}

@available(SwiftUI_v6_0, *)
extension View {
    nonisolated public func glassEffectTransition(_ transition: GlassEffectTransition) -> some View {
        self
    }
}

private func glassCornerRadius(of shape: some Shape, in size: CGSize) -> CGFloat {
    if let rounded = shape as? RoundedRectangle {
        return rounded.cornerSize.width
    }
    if shape is Capsule || shape is Circle || "\(type(of: shape))" == "DefaultGlassEffectShape" {
        return min(size.width, size.height) / 2
    }
    return 0
}

private struct GlassHost: NSViewRepresentable {
    var glass: Glass
    var radius: CGFloat

    func makeNSView(context: Context) -> NSView {
        // by name: the class is new in macOS 26
        let type = NSClassFromString("NSGlassEffectView") as? NSView.Type
        return type?.init(frame: .zero) ?? NSVisualEffectView()
    }

    func updateNSView(_ view: NSView, context: Context) {
        if view.responds(to: NSSelectorFromString("setCornerRadius:")) {
            view.setValue(radius, forKey: "cornerRadius")
        }
        if view.responds(to: NSSelectorFromString("setStyle:")) {
            // NSGlassEffectView.Style: regular 0, clear 1
            view.setValue(glass.variant == .clear ? 1 : 0, forKey: "style")
        }
    }
}

#endif
