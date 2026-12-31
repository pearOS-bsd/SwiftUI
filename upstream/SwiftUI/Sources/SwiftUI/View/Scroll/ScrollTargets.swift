//
//  ScrollTargets.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).  Scroll target behaviours, scroll phases, anchors and positions.
//  Differences from Apple's: a behaviour is asked once the wheel rests (there is no deceleration target), the
//  targets of view aligned scrolling are the views that have an `id`, and ScrollPosition is not updated by the
//  user's scrolling.

public import Foundation
public import OpenCoreGraphicsShims
@_spi(ForSwiftUIOnly)
public import SwiftUICore

// MARK: - Targets

@available(SwiftUI_v5_0, *)
@dynamicMemberLookup
public struct ScrollTargetBehaviorContext {
    public var originalTarget: ScrollTarget
    public var velocity: CGVector
    public var contentSize: CGSize
    public var containerSize: CGSize
    public var axes: Axis.Set
    var environment = EnvironmentValues()
    /// The frames of the targets, in the coordinates of the content.
    var targets: [CGRect] = []

    public subscript<T>(dynamicMember keyPath: KeyPath<EnvironmentValues, T>) -> T {
        environment[keyPath: keyPath]
    }
}

@available(SwiftUI_v6_0, *)
public struct ScrollTargetBehaviorProperties: Equatable, Sendable {
    public var limitsScrolls = false

    public init() {}
}

@available(SwiftUI_v6_0, *)
public struct ScrollTargetBehaviorPropertiesContext {
    public var environment: EnvironmentValues
    public var axes: Axis.Set
}

@available(SwiftUI_v6_0, *)
public struct _ScrollTargetBehaviorEnvironmentContext {}

// MARK: - ScrollTargetBehavior

@available(SwiftUI_v5_0, *)
public protocol ScrollTargetBehavior {
    func updateTarget(_ target: inout ScrollTarget, context: Self.TargetContext)

    @available(SwiftUI_v6_0, *)
    func properties(context: Self.PropertiesContext) -> Self.Properties

    typealias TargetContext = ScrollTargetBehaviorContext

    @available(SwiftUI_v6_0, *)
    typealias Properties = ScrollTargetBehaviorProperties

    @available(SwiftUI_v6_0, *)
    typealias PropertiesContext = ScrollTargetBehaviorPropertiesContext

    static func _makeInputs(_ behavior: _GraphValue<Self>, inputs: inout _ViewInputs)

    @available(SwiftUI_v6_0, *)
    func _updateEnvironment(_ env: inout EnvironmentValues, context: _ScrollTargetBehaviorEnvironmentContext)
}

@available(SwiftUI_v5_0, *)
extension ScrollTargetBehavior {
    public static func _makeInputs(_ behavior: _GraphValue<Self>, inputs: inout _ViewInputs) {}
}

@available(SwiftUI_v6_0, *)
extension ScrollTargetBehavior {
    public func _updateEnvironment(_ env: inout EnvironmentValues, context: _ScrollTargetBehaviorEnvironmentContext) {}

    public func properties(context: ScrollTargetBehaviorPropertiesContext) -> ScrollTargetBehaviorProperties {
        ScrollTargetBehaviorProperties()
    }
}

/// Rounds the target to a whole page of the container.
@available(SwiftUI_v5_0, *)
public struct PagingScrollTargetBehavior: ScrollTargetBehavior {
    public init() {}

    public func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
        func page(_ value: CGFloat, _ length: CGFloat) -> CGFloat {
            length > 0 ? (value / length).rounded() * length : value
        }
        if context.axes.contains(.horizontal) {
            target.rect.origin.x = page(target.rect.origin.x, context.containerSize.width)
        }
        if context.axes.contains(.vertical) {
            target.rect.origin.y = page(target.rect.origin.y, context.containerSize.height)
        }
    }
}

@available(SwiftUI_v5_0, *)
extension ScrollTargetBehavior where Self == PagingScrollTargetBehavior {
    public static var paging: PagingScrollTargetBehavior { PagingScrollTargetBehavior() }
}

/// Moves the target to the nearest view's leading edge.
@available(SwiftUI_v5_0, *)
public struct ViewAlignedScrollTargetBehavior: ScrollTargetBehavior {
    public struct LimitBehavior {
        enum Kind { case automatic, always, alwaysByFew, alwaysByOne, never }

        var kind: Kind

        public static var automatic: LimitBehavior { .init(kind: .automatic) }
        public static var always: LimitBehavior { .init(kind: .always) }
        public static var alwaysByFew: LimitBehavior { .init(kind: .alwaysByFew) }
        public static var alwaysByOne: LimitBehavior { .init(kind: .alwaysByOne) }
        public static var never: LimitBehavior { .init(kind: .never) }
    }

    var limitBehavior: LimitBehavior
    var anchor: UnitPoint?

    public init(limitBehavior: LimitBehavior = .automatic) {
        self.limitBehavior = limitBehavior
    }

    public init(limitBehavior: LimitBehavior, anchor: UnitPoint?) {
        self.limitBehavior = limitBehavior
        self.anchor = anchor
    }

    public func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
        let unit = anchor ?? .topLeading
        func nearest(_ value: CGFloat, _ candidates: [CGFloat]) -> CGFloat {
            candidates.min { abs($0 - value) < abs($1 - value) } ?? value
        }
        if context.axes.contains(.horizontal) {
            let shift = unit.x * context.containerSize.width
            target.rect.origin.x = nearest(target.rect.origin.x, context.targets.map { $0.minX + unit.x * $0.width - shift })
        }
        if context.axes.contains(.vertical) {
            let shift = unit.y * context.containerSize.height
            target.rect.origin.y = nearest(target.rect.origin.y, context.targets.map { $0.minY + unit.y * $0.height - shift })
        }
    }
}

@available(SwiftUI_v5_0, *)
extension ScrollTargetBehavior where Self == ViewAlignedScrollTargetBehavior {
    public static var viewAligned: ViewAlignedScrollTargetBehavior { ViewAlignedScrollTargetBehavior() }

    public static func viewAligned(limitBehavior: ViewAlignedScrollTargetBehavior.LimitBehavior) -> Self {
        ViewAlignedScrollTargetBehavior(limitBehavior: limitBehavior)
    }

    public static func viewAligned(limitBehavior: ViewAlignedScrollTargetBehavior.LimitBehavior, anchor: UnitPoint?) -> Self {
        ViewAlignedScrollTargetBehavior(limitBehavior: limitBehavior, anchor: anchor)
    }
}

@available(SwiftUI_v6_0, *)
@frozen
public struct AnyScrollTargetBehavior: ScrollTargetBehavior {
    public var base: any ScrollTargetBehavior

    @inlinable
    public init(_ base: some ScrollTargetBehavior) {
        self.base = base
    }

    @inlinable
    public func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
        base.updateTarget(&target, context: context)
    }

    @inlinable
    public func _updateEnvironment(_ env: inout EnvironmentValues, context: _ScrollTargetBehaviorEnvironmentContext) {
        base._updateEnvironment(&env, context: context)
    }
}

@available(SwiftUI_v6_0, *)
extension AnyScrollTargetBehavior {
    @inlinable
    public func properties(context: PropertiesContext) -> Properties {
        base.properties(context: context)
    }
}

// MARK: - Phases

@available(SwiftUI_v6_0, *)
@frozen
public enum ScrollPhase: Equatable, Hashable, Sendable, CustomDebugStringConvertible {
    case idle
    case tracking
    case interacting
    case decelerating
    case animating

    public var isScrolling: Bool { self != .idle }

    public var debugDescription: String {
        switch self {
        case .idle: "idle"
        case .tracking: "tracking"
        case .interacting: "interacting"
        case .decelerating: "decelerating"
        case .animating: "animating"
        }
    }
}

@available(SwiftUI_v6_0, *)
public struct ScrollPhaseChangeContext {
    public var geometry: ScrollGeometry
    public var velocity: CGVector?
}

struct ScrollPhaseObserver {
    var changed: (ScrollPhase, ScrollPhase, ScrollGeometry) -> Void
}

// MARK: - Anchors

@available(SwiftUI_v6_0, *)
public struct ScrollAnchorRole: Hashable, Sendable {
    enum Kind: Hashable, Sendable { case initialOffset, sizeChanges, alignment }

    var kind: Kind

    public static var initialOffset: ScrollAnchorRole { .init(kind: .initialOffset) }
    public static var sizeChanges: ScrollAnchorRole { .init(kind: .sizeChanges) }
    public static var alignment: ScrollAnchorRole { .init(kind: .alignment) }
}

// MARK: - Environment

/// What the scroll views below an environment are asked to do.
struct ScrollOptions {
    var behavior: (any ScrollTargetBehavior)?
    var initialAnchor: UnitPoint?
    var phaseObservers: [ScrollPhaseObserver] = []
}

private struct ScrollOptionsKey: EnvironmentKey {
    static var defaultValue: ScrollOptions { .init() }
}

extension EnvironmentValues {
    var scrollOptions: ScrollOptions {
        get { self[ScrollOptionsKey.self] }
        set { self[ScrollOptionsKey.self] = newValue }
    }
}

// MARK: - View modifiers

@available(SwiftUI_v5_0, *)
extension View {
    public func scrollTargetBehavior(_ behavior: some ScrollTargetBehavior) -> some View {
        transformEnvironment(\.scrollOptions) { $0.behavior = behavior }
    }

    /// Links only: ours takes the views that have an `id` as targets, with or without a target layout.
    public func scrollTargetLayout(isEnabled: Bool = true) -> some View {
        self
    }

    public func defaultScrollAnchor(_ anchor: UnitPoint?) -> some View {
        transformEnvironment(\.scrollOptions) { $0.initialAnchor = anchor }
    }
}

@available(SwiftUI_v6_0, *)
extension View {
    /// Only the initial offset is anchored; the other roles link and do nothing.
    public func defaultScrollAnchor(_ anchor: UnitPoint?, for role: ScrollAnchorRole) -> some View {
        transformEnvironment(\.scrollOptions) { options in
            if role == .initialOffset { options.initialAnchor = anchor }
        }
    }

    public func onScrollPhaseChange(
        _ action: @escaping (_ oldPhase: ScrollPhase, _ newPhase: ScrollPhase) -> Void
    ) -> some View {
        transformEnvironment(\.scrollOptions) { options in
            options.phaseObservers.append(ScrollPhaseObserver { old, new, _ in action(old, new) })
        }
    }

    public func onScrollPhaseChange(
        _ action: @escaping (_ oldPhase: ScrollPhase, _ newPhase: ScrollPhase, _ context: ScrollPhaseChangeContext) -> Void
    ) -> some View {
        transformEnvironment(\.scrollOptions) { options in
            options.phaseObservers.append(ScrollPhaseObserver { old, new, geometry in
                action(old, new, ScrollPhaseChangeContext(geometry: geometry, velocity: nil))
            })
        }
    }

    public func onScrollVisibilityChange(threshold: Double = 0.5, _ action: @escaping (Bool) -> Void) -> some View {
        modifier(ScrollVisibility(threshold: threshold, action: action))
    }

    /// Links only: no identifiers are reported.
    public func onScrollTargetVisibilityChange<ID>(
        idType: ID.Type,
        threshold: Double = 0.5,
        _ action: @escaping ([ID]) -> Void
    ) -> some View where ID: Hashable {
        self
    }
}

/// How much of a view its scroll view shows.
private final class VisibilityState {
    var visible: Bool?
}

private struct ScrollVisibility: ViewModifier {
    var threshold: Double
    var action: (Bool) -> Void

    @Environment(\.containerMetrics) private var metrics
    @State private var state = VisibilityState()

    private func report(_ frame: CGRect) {
        var shown = 1.0
        if let metrics, frame.width > 0, frame.height > 0 {
            let part = frame.intersection(CGRect(origin: metrics.origin, size: metrics.viewport))
            shown = part.isNull ? 0 : Double(part.width * part.height / (frame.width * frame.height))
        }
        let visible = shown >= threshold && shown > 0
        guard visible != state.visible else { return }
        // Apple's says nothing for a view that starts off screen
        let first = state.visible == nil
        state.visible = visible
        guard visible || !first else { return }
        DispatchQueue.main.async { action(visible) }
    }

    func body(content: Content) -> some View {
        content.background(GeometryReader { geometry in
            let _ = report(geometry.frame(in: .global))
            Color.clear
        })
    }
}

// MARK: - ScrollPosition

private struct ScrollPositionModifier: ViewModifier {
    @Binding var position: ScrollPosition
    var anchor: UnitPoint?

    private func apply(_ proxy: ScrollViewProxy) {
        switch position.target {
        case .none:
            break
        case let .id(id, own):
            proxy.scrollTo(id, anchor: own ?? anchor)
        case let .edge(edge):
            proxy.registry.scrollAll(to: edge == .bottom ? .bottom : edge == .trailing ? .trailing : .top)
        case let .point(x, y):
            proxy.setContentOffset(CGPoint(x: x ?? 0, y: y ?? 0))
        }
    }

    func body(content: Content) -> some View {
        ScrollViewReader { proxy in
            content
                .onAppear {
                    DispatchQueue.main.async { apply(proxy) }
                }
                .onChange(of: position) {
                    apply(proxy)
                }
        }
    }
}

@available(SwiftUI_v6_0, *)
extension View {
    public func scrollPosition(_ position: Binding<ScrollPosition>, anchor: UnitPoint? = nil) -> some View {
        modifier(ScrollPositionModifier(position: position, anchor: anchor))
    }
}
