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
        modifier(GlassEffectModifier(glass: glass, shape: shape))
    }
}

private struct GlassEffectModifier<S: Shape>: ViewModifier {
    var glass: Glass
    var shape: S
    @Environment(\.isInGlassContainer) private var contained

    func body(content: Content) -> some View {
        if glass.variant == .identity {
            content
        } else if contained {
            // the container makes the glass: views of one container merge
            content.background {
                GeometryReader { geometry in
                    Color.clear.preference(key: GlassShapesKey.self, value: [GlassShape(
                        frame: geometry.frame(in: .global),
                        glass: glass,
                        radius: glassCornerRadius(of: shape, in: geometry.size)
                    )])
                }
            }
        } else {
            content.background {
                GeometryReader { geometry in
                    GlassHost(glass: glass, radius: glassCornerRadius(of: shape, in: geometry.size))
                }
            }
        }
    }
}

private struct GlassShape: Equatable {
    var frame: CGRect
    var glass: Glass
    var radius: CGFloat
}

private struct GlassShapesKey: PreferenceKey {
    static var defaultValue: [GlassShape] { [] }

    static func reduce(value: inout [GlassShape], nextValue: () -> [GlassShape]) {
        value += nextValue()
    }
}

private struct IsInGlassContainerKey: EnvironmentKey {
    static var defaultValue: Bool { false }
}

extension EnvironmentValues {
    fileprivate var isInGlassContainer: Bool {
        get { self[IsInGlassContainerKey.self] }
        set { self[IsInGlassContainerKey.self] = newValue }
    }
}

// MARK: - GlassEffectContainer

/// Glass shapes that are near each other merge: AppKit's NSGlassEffectContainerView behind the content, with a glass
/// view at the place of each `glassEffect` inside.
@available(SwiftUI_v6_0, *)
public struct GlassEffectContainer<Content>: View where Content: View {
    var spacing: CGFloat?
    var content: Content

    public init(spacing: CGFloat? = nil, @ViewBuilder content: () -> Content) {
        self.spacing = spacing
        self.content = content()
    }

    @State private var shapes: [GlassShape] = []

    public var body: some View {
        content
            .environment(\.isInGlassContainer, true)
            .onPreferenceChange(GlassShapesKey.self) { shapes = $0 }
            // what is inside is drawn here; a container around this one does not draw it again
            .transformPreference(GlassShapesKey.self) { $0 = [] }
            .background {
                GeometryReader { geometry in
                    let origin = geometry.frame(in: .global).origin
                    GlassContainerHost(spacing: spacing, shapes: shapes.map { shape in
                        (shape.frame.offsetBy(dx: -origin.x, dy: -origin.y), shape.glass, shape.radius)
                    })
                }
            }
    }
}

private struct GlassContainerHost: NSViewRepresentable {
    var spacing: CGFloat?
    var shapes: [(CGRect, Glass, CGFloat)]

    final class Content: NSView {
        override var isFlipped: Bool { true }
    }

    func makeNSView(context: Context) -> NSView {
        // by name: the classes are new in macOS 26
        guard let type = NSClassFromString("NSGlassEffectContainerView") as? NSView.Type else {
            return Content()
        }
        let view = type.init(frame: .zero)
        view.setValue(Content(), forKey: "contentView")
        return view
    }

    func updateNSView(_ view: NSView, context: Context) {
        // without a spacing Apple's merges shapes 2 points apart and not 6 (tests/effects)
        let spacing = spacing ?? 4
        if view.responds(to: NSSelectorFromString("setSpacing:")) {
            view.setValue(spacing, forKey: "spacing")
        }
        let content = view.responds(to: NSSelectorFromString("contentView"))
            ? view.value(forKey: "contentView") as? NSView ?? view : view
        while content.subviews.count > shapes.count {
            content.subviews.last?.removeFromSuperview()
        }
        while content.subviews.count < shapes.count {
            content.addSubview(makeGlassView())
        }
        for (child, shape) in zip(content.subviews, shapes) {
            child.frame = shape.0
            update(child, glass: shape.1, radius: shape.2)
        }
    }
}

private func makeGlassView() -> NSView {
    let type = NSClassFromString("NSGlassEffectView") as? NSView.Type
    return type?.init(frame: .zero) ?? NSVisualEffectView()
}

private func update(_ view: NSView, glass: Glass, radius: CGFloat) {
    if view.responds(to: NSSelectorFromString("setCornerRadius:")) {
        view.setValue(radius, forKey: "cornerRadius")
    }
    if view.responds(to: NSSelectorFromString("setStyle:")) {
        // NSGlassEffectView.Style: regular 0, clear 1
        view.setValue(glass.variant == .clear ? 1 : 0, forKey: "style")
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

    func makeNSView(context: Context) -> NSView { makeGlassView() }

    func updateNSView(_ view: NSView, context: Context) {
        update(view, glass: glass, radius: radius)
    }
}

#endif
