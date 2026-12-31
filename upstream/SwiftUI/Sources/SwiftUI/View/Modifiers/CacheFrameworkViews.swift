//
//  CacheFrameworkViews.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).  Shapes, sizing, navigation and control types that the frameworks listed in
//  CacheFrameworkNames.swift use.

#if os(macOS)
import AppKit
public import CoreGraphics
public import Foundation
@_spi(ForSwiftUIOnly)
public import SwiftUICore
#if canImport(Symbols)
public import Symbols
#endif

// MARK: - Shapes

@available(SwiftUI_v1_0, *)
@frozen
public struct OffsetShape<Content>: Shape where Content: Shape {
    public var shape: Content
    public var offset: CGSize

    @inlinable
    public init(shape: Content, offset: CGSize) {
        self.shape = shape
        self.offset = offset
    }

    nonisolated public func path(in rect: CGRect) -> Path {
        shape.path(in: rect).applying(CGAffineTransform(translationX: offset.width, y: offset.height))
    }

    public var animatableData: AnimatablePair<Content.AnimatableData, CGSize.AnimatableData> {
        get { .init(shape.animatableData, offset.animatableData) }
        set {
            shape.animatableData = newValue.first
            offset.animatableData = newValue.second
        }
    }

    nonisolated public func sizeThatFits(_ proposal: ProposedViewSize) -> CGSize {
        shape.sizeThatFits(proposal)
    }
}

@available(SwiftUI_v1_0, *)
@frozen
public struct RotatedShape<Content>: Shape where Content: Shape {
    public var shape: Content
    public var angle: Angle
    public var anchor: UnitPoint

    @inlinable
    public init(shape: Content, angle: Angle, anchor: UnitPoint = .center) {
        self.shape = shape
        self.angle = angle
        self.anchor = anchor
    }

    nonisolated public func path(in rect: CGRect) -> Path {
        let x = rect.minX + rect.width * anchor.x
        let y = rect.minY + rect.height * anchor.y
        let transform = CGAffineTransform(translationX: x, y: y)
            .rotated(by: CGFloat(angle.radians))
            .translatedBy(x: -x, y: -y)
        return shape.path(in: rect).applying(transform)
    }

    public var animatableData: AnimatablePair<Content.AnimatableData, AnimatablePair<Angle.AnimatableData, UnitPoint.AnimatableData>> {
        get { .init(shape.animatableData, .init(angle.animatableData, anchor.animatableData)) }
        set {
            shape.animatableData = newValue.first
            angle.animatableData = newValue.second.first
            anchor.animatableData = newValue.second.second
        }
    }

    nonisolated public func sizeThatFits(_ proposal: ProposedViewSize) -> CGSize {
        shape.sizeThatFits(proposal)
    }
}

/// A shape drawn in a given size.
private struct SizedShape<Content: Shape>: Shape {
    var shape: Content
    var size: CGSize
    var anchor: UnitPoint

    nonisolated func path(in rect: CGRect) -> Path {
        shape.path(in: CGRect(
            x: rect.minX + (rect.width - size.width) * anchor.x,
            y: rect.minY + (rect.height - size.height) * anchor.y,
            width: size.width,
            height: size.height
        ))
    }

    nonisolated func sizeThatFits(_ proposal: ProposedViewSize) -> CGSize {
        size
    }
}

@available(SwiftUI_v1_0, *)
extension Shape {
    @inlinable
    nonisolated public func offset(_ offset: CGSize) -> OffsetShape<Self> {
        OffsetShape(shape: self, offset: offset)
    }

    @inlinable
    nonisolated public func offset(x: CGFloat = 0, y: CGFloat = 0) -> OffsetShape<Self> {
        OffsetShape(shape: self, offset: CGSize(width: x, height: y))
    }

    @inlinable
    nonisolated public func rotation(_ angle: Angle, anchor: UnitPoint = .center) -> RotatedShape<Self> {
        RotatedShape(shape: self, angle: angle, anchor: anchor)
    }

    nonisolated public func size(_ size: CGSize, anchor: UnitPoint) -> some Shape {
        SizedShape(shape: self, size: size, anchor: anchor)
    }
}

@available(SwiftUI_v4_0, *)
@frozen
public struct AnyShape: Shape, @unchecked Sendable {
    @usableFromInline
    var draw: (CGRect) -> Path
    @usableFromInline
    var measure: (ProposedViewSize) -> CGSize

    public init<S>(_ shape: S) where S: Shape {
        draw = { shape.path(in: $0) }
        measure = { shape.sizeThatFits($0) }
    }

    nonisolated public func path(in rect: CGRect) -> Path {
        draw(rect)
    }

    nonisolated public func sizeThatFits(_ proposal: ProposedViewSize) -> CGSize {
        measure(proposal)
    }
}

// MARK: - Sizing of presentations (links only: our sheets and windows keep their fitted size)

@available(SwiftUI_v6_0, *)
public struct PresentationSizingRoot {
    var size: CGSize = .zero

    public func sizeThatFits(_ proposal: ProposedViewSize) -> CGSize {
        proposal.replacingUnspecifiedDimensions(by: size)
    }
}

@available(SwiftUI_v6_0, *)
public struct PresentationSizingContext {}

@available(SwiftUI_v6_0, *)
public struct PresentationSubview {}

@available(SwiftUI_v6_0, *)
public struct PresentationSizingOptions: OptionSet, Sendable {
    public var rawValue: Int

    public init(rawValue: Int) {
        self.rawValue = rawValue
    }
}

@available(SwiftUI_v6_0, *)
public protocol PresentationSizing {
    func proposedSize(for root: PresentationSizingRoot, context: PresentationSizingContext) -> ProposedViewSize
    func sizingOptions(context: PresentationSizingContext) -> PresentationSizingOptions
}

@available(SwiftUI_v6_0, *)
extension PresentationSizing {
    public func proposedSize(for root: PresentationSubview, context: PresentationSizingContext) -> ProposedViewSize {
        .unspecified
    }

    public func sizingOptions(context: PresentationSizingContext) -> PresentationSizingOptions {
        []
    }
}

@available(SwiftUI_v6_0, *)
public struct AutomaticPresentationSizing: PresentationSizing, Sendable {
    public func proposedSize(for root: PresentationSizingRoot, context: PresentationSizingContext) -> ProposedViewSize {
        .unspecified
    }
}

@available(SwiftUI_v6_0, *)
public struct FormPresentationSizing: PresentationSizing, Sendable {
    public func proposedSize(for root: PresentationSizingRoot, context: PresentationSizingContext) -> ProposedViewSize {
        .unspecified
    }
}

@available(SwiftUI_v6_0, *)
public struct PagePresentationSizing: PresentationSizing, Sendable {
    public func proposedSize(for root: PresentationSizingRoot, context: PresentationSizingContext) -> ProposedViewSize {
        .unspecified
    }
}

@available(SwiftUI_v6_0, *)
public struct FittedPresentationSizing: PresentationSizing, Sendable {
    public func proposedSize(for root: PresentationSizingRoot, context: PresentationSizingContext) -> ProposedViewSize {
        .unspecified
    }
}

@available(SwiftUI_v6_0, *)
extension PresentationSizing where Self == AutomaticPresentationSizing {
    public static var automatic: AutomaticPresentationSizing { .init() }
}

@available(SwiftUI_v6_0, *)
extension PresentationSizing where Self == FormPresentationSizing {
    public static var form: FormPresentationSizing { .init() }
}

@available(SwiftUI_v6_0, *)
extension PresentationSizing where Self == PagePresentationSizing {
    public static var page: PagePresentationSizing { .init() }
}

@available(SwiftUI_v6_0, *)
extension PresentationSizing where Self == FittedPresentationSizing {
    public static var fitted: FittedPresentationSizing { .init() }
}

@available(SwiftUI_v6_0, *)
extension View {
    public func presentationSizing(_ sizing: some PresentationSizing) -> some View { self }
}

// MARK: - Navigation transitions (links only)

@available(SwiftUI_v6_0, *)
public struct _NavigationTransitionInputs: Sendable {}

@available(SwiftUI_v6_0, *)
public struct _NavigationTransitionOutputs: Sendable {}

@available(SwiftUI_v6_0, *)
public protocol NavigationTransition {
    func _outputs(for inputs: _NavigationTransitionInputs) -> _NavigationTransitionOutputs
}

@available(SwiftUI_v6_0, *)
public struct AutomaticNavigationTransition: NavigationTransition {
    public func _outputs(for inputs: _NavigationTransitionInputs) -> _NavigationTransitionOutputs {
        .init()
    }
}

@available(SwiftUI_v6_0, *)
extension NavigationTransition where Self == AutomaticNavigationTransition {
    public static var automatic: AutomaticNavigationTransition { .init() }
}

@available(SwiftUI_v6_0, *)
extension View {
    public func navigationTransition(_ style: some NavigationTransition) -> some View { self }
}

// MARK: - Buttons

@available(SwiftUI_v6_0, *)
public struct DefaultButtonLabel: View {
    var role: ButtonRole

    public var body: some View {
        if role == .cancel {
            Text("Cancel")
        } else if role == .destructive {
            Text("Delete")
        } else if role == .close {
            Text("Close")
        } else {
            Text("Done")
        }
    }
}

@available(SwiftUI_v6_0, *)
extension Button where Label == DefaultButtonLabel {
    public init(role: ButtonRole, action: @escaping @MainActor () -> Void) {
        self.init(role: role, action: action) {
            DefaultButtonLabel(role: role)
        }
    }
}

@available(SwiftUI_v7_0, *)
public struct GlassProminentButtonStyle: PrimitiveButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        Button(role: configuration.role) {
            configuration.trigger()
        } label: {
            configuration.label
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .glassEffect(.regular.tint(.accentColor).interactive())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

@available(*, unavailable)
extension GlassProminentButtonStyle: Sendable {}

public struct GroupedFormNavigationLinkButtonStyle: PrimitiveButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        Button(role: configuration.role) {
            configuration.trigger()
        } label: {
            HStack {
                configuration.label
                Spacer()
                Image(systemName: "chevron.forward")
                    .foregroundStyle(.secondary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Forms

public struct FormFooterContent<Content, Footer>: View where Content: View, Footer: View {
    var content: Content
    var footer: Footer

    public var body: some View {
        content
        footer
    }
}

extension Form {
    public init<C, F>(@ViewBuilder content: () -> C, @ViewBuilder footer: () -> F)
    where Content == FormFooterContent<C, F>, C: View, F: View {
        let content = content()
        let footer = footer()
        self.init {
            FormFooterContent(content: content, footer: footer)
        }
    }
}

// MARK: - Navigation

@available(SwiftUI_v1_0, *)
public struct NavigationView<Content>: View where Content: View {
    var content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    /// A stack: the columns of Apple's macOS navigation view are not made.
    public var body: some View {
        NavigationStack {
            content
        }
    }
}

@available(SwiftUI_v4_0, *)
extension NavigationPath {
    public struct CollectionProxy: RandomAccessCollection {
        var elements: [AnyHashable]

        public var startIndex: Int { elements.startIndex }

        public var endIndex: Int { elements.endIndex }

        public subscript(position: Int) -> any Hashable {
            elements[position].base as! any Hashable
        }
    }

    public func withCollectionProxy(_ body: (CollectionProxy) -> Void) {
        body(CollectionProxy(elements: elements))
    }
}

@available(SwiftUI_v4_0, *)
extension NavigationLink where Destination == Never {
    public init<P>(value: P?, @ViewBuilder label: () -> Label) where P: Decodable, P: Encodable, P: Hashable {
        self.init(label: label(), value: value.map { AnyHashable($0) })
    }
}

extension ForEach {
    /// Links only: views are not reused by this identifier.
    public func reuseID<R>(_ keyPath: KeyPath<Data.Element, R>) -> ForEach<Data, ID, Content> where R: Hashable {
        self
    }
}

// MARK: - Test harness (links only)

extension NSHostingView {
    public func runTest(_ name: String, options: [AnyHashable: Any]) {
        NSLog("PPT test %@ is not run", name)
    }
}

extension NSHostingController {
    public func runTest(_ name: String, options: [AnyHashable: Any]) {
        NSLog("PPT test %@ is not run", name)
    }
}

// MARK: - Animations and transitions

@available(SwiftUI_v5_0, *)
extension Animation {
    public static func interpolatingSpring(_ spring: Spring, initialVelocity: Double = 0) -> Animation {
        .interpolatingSpring(
            mass: spring.mass, stiffness: spring.stiffness, damping: spring.damping, initialVelocity: initialVelocity
        )
    }
}

#if canImport(Symbols)
@available(SwiftUI_v5_0, *)
extension ContentTransition {
    /// Links only: the symbol is replaced without its effect.
    public static func symbolEffect<T>(_ effect: T, options: Symbols.SymbolEffectOptions = .default) -> ContentTransition
    where T: Symbols.ContentTransitionSymbolEffect, T: Symbols.SymbolEffect {
        .opacity
    }
}
#endif

// MARK: - Sections of a picker

@_spi(_)
extension Section where Parent == Text, Footer == EmptyView, Content: PickerContent {
    public init<S, V>(_ title: S, @PickerBuilder<V> content: () -> Content) where S: StringProtocol, V == Content.SelectionValue {
        self.init(header: Text(title), content: content(), footer: EmptyView())
    }
}

// MARK: - Shadow of a shape

@available(SwiftUI_v2_0, *)
@frozen
public struct _ShadowView<Content>: View where Content: Shape {
    public var shape: Content
    public var effect: _ShadowEffect

    @inlinable
    public init(shape: Content, effect: _ShadowEffect) {
        self.shape = shape
        self.effect = effect
    }

    /// Only the shadow is drawn, not the shape that casts it.
    public var body: some View {
        shape.fill(effect.color).blur(radius: effect.radius).offset(effect.offset)
    }
}

// MARK: - Right to left

@frozen
public struct _FlipForRTLEffect: ViewModifier, Equatable {
    public var isEnabled: Bool

    @inlinable
    public init(isEnabled: Bool) {
        self.isEnabled = isEnabled
    }

    public func body(content: Content) -> some View {
        content.modifier(FlipInRightToLeft(isEnabled: isEnabled))
    }
}

private struct FlipInRightToLeft: ViewModifier {
    var isEnabled: Bool
    @Environment(\.layoutDirection) private var direction

    func body(content: Content) -> some View {
        content.scaleEffect(x: isEnabled && direction == .rightToLeft ? -1 : 1, y: 1)
    }
}

// MARK: - Preferences read by views
// Partial: these give the closure the key's default value; the values set by the subtree are not passed on.

public struct _PreferenceValue<Key> where Key: PreferenceKey {
    init() {}
}

@frozen
public struct _PreferenceReadingView<Key, Content>: View where Key: PreferenceKey, Content: View {
    public var value: _PreferenceValue<Key>
    public var transform: (Key.Value) -> Content

    @inlinable
    public init(value: _PreferenceValue<Key>, transform: @escaping (Key.Value) -> Content) {
        self.value = value
        self.transform = transform
    }

    public var body: some View {
        transform(Key.defaultValue)
    }
}

@frozen
public struct _DelayedPreferenceView<Key, Content>: View where Key: PreferenceKey, Content: View {
    public var transform: (_PreferenceValue<Key>) -> Content

    @inlinable
    public init(transform: @escaping (_PreferenceValue<Key>) -> Content) {
        self.transform = transform
    }

    public var body: some View {
        transform(_PreferenceValue<Key>())
    }
}

@frozen
public struct _OverlayPreferenceModifier<Key, Overlay> where Key: PreferenceKey, Overlay: View {
    public var transform: (Key.Value) -> Overlay
    public var alignment: Alignment

    @inlinable
    public init(alignment: Alignment, @ViewBuilder transform: @escaping (Key.Value) -> Overlay) {
        self.transform = transform
        self.alignment = alignment
    }
}

extension _OverlayPreferenceModifier: ViewModifier {
    public func body(content: Content) -> some View {
        content.overlay(alignment: alignment) {
            transform(Key.defaultValue)
        }
    }
}
#endif
