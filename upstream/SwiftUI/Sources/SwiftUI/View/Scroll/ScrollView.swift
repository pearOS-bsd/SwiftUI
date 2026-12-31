//
//  ScrollView.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).  The layout numbers were measured against Apple's SwiftUI on
//  macOS 26.7.2 (tests/probe-lists).
//
//  Apple backs the macOS ScrollView with an NSScrollView.  Here the content stays in the same view graph
//  and the view is moved by an offset: the layout, preferences and environment work as in any container,
//  scroll wheel events are read through AppKit (ScrollWheel.swift).

#if os(macOS)
import AppKit
#endif
@_spi(ForSwiftUIOnly)
public import Foundation
public import SwiftUICore

// MARK: - ScrollView

/// A scrollable view.
@available(SwiftUI_v1_0, *)
public struct ScrollView<Content>: View where Content: View {
    /// The scroll view's content.
    public var content: Content

    /// The scrollable axes of the scroll view.
    public var axes: Axis.Set

    /// A value that indicates whether the scroll view displays the scrollable
    /// component of the content offset, in a way that's suitable for the
    /// platform.
    public var showsIndicators: Bool

    // pearOS: kept, ours does not bounce
    public var _alwaysBounceAxes: Axis.Set = []

    /// Creates a new instance that's scrollable in the direction of the given
    /// axis and can show indicators while scrolling.
    public init(_ axes: Axis.Set = .vertical, showsIndicators: Bool = true, @ViewBuilder content: () -> Content) {
        self.content = content()
        self.axes = axes
        self.showsIndicators = showsIndicators
    }

    public var body: some View {
        ScrollViewBody(axes: axes, showsIndicators: showsIndicators, content: content)
    }
}

@available(*, unavailable)
extension ScrollView: Sendable {}

@available(SwiftUI_v1_0, *)
extension ScrollView {
    /// Creates a new instance that's scrollable in the direction of the given
    /// axis.
    @_alwaysEmitIntoClient
    nonisolated public init(_ axes: Axis.Set = .vertical, @ViewBuilder content: () -> Content) {
        self.init(axes, showsIndicators: true, content: content)
    }
}

// MARK: - ScrollIndicatorVisibility

/// The visibility of scroll indicators of a UI element.
@available(SwiftUI_v4_0, *)
public struct ScrollIndicatorVisibility: Equatable, Sendable {
    enum Role: Equatable, Sendable {
        case automatic, visible, hidden, never
    }

    var role: Role

    public static var automatic: ScrollIndicatorVisibility { .init(role: .automatic) }
    public static var visible: ScrollIndicatorVisibility { .init(role: .visible) }
    public static var hidden: ScrollIndicatorVisibility { .init(role: .hidden) }
    public static var never: ScrollIndicatorVisibility { .init(role: .never) }
}

private struct ScrollIndicatorsKey: EnvironmentKey {
    static var defaultValue: (vertical: ScrollIndicatorVisibility, horizontal: ScrollIndicatorVisibility) {
        (.automatic, .automatic)
    }
}

private struct ScrollDisabledKey: EnvironmentKey {
    static var defaultValue: Bool { false }
}

extension EnvironmentValues {
    var scrollIndicatorVisibility: (vertical: ScrollIndicatorVisibility, horizontal: ScrollIndicatorVisibility) {
        get { self[ScrollIndicatorsKey.self] }
        set { self[ScrollIndicatorsKey.self] = newValue }
    }

    var isScrollDisabled: Bool {
        get { self[ScrollDisabledKey.self] }
        set { self[ScrollDisabledKey.self] = newValue }
    }
}

@available(SwiftUI_v1_0, *)
extension View {
    /// Sets the visibility of scroll indicators within this view.
    @available(SwiftUI_v4_0, *)
    nonisolated public func scrollIndicators(
        _ visibility: ScrollIndicatorVisibility,
        axes: Axis.Set = [.vertical, .horizontal]
    ) -> some View {
        transformEnvironment(\.scrollIndicatorVisibility) { value in
            if axes.contains(.vertical) { value.vertical = visibility }
            if axes.contains(.horizontal) { value.horizontal = visibility }
        }
    }

    /// Disables or enables scrolling in scrollable views.
    @available(SwiftUI_v4_0, *)
    nonisolated public func scrollDisabled(_ disabled: Bool) -> some View {
        environment(\.isScrollDisabled, disabled)
    }
}

// MARK: - ScrollMetrics

/// Sizes of the last layout pass.  The layout writes them, the wheel handler reads them.
final class ScrollMetrics {
    var viewport: CGSize = .zero
    /// What was proposed to the scroll view: the container of `containerRelativeFrame`.
    var container: CGSize = .zero
    var content: CGSize = .zero
    /// Where the viewport is in the window.
    var origin: CGPoint = .zero

    var maximumOffset: CGSize {
        CGSize(
            width: max(0, content.width - viewport.width),
            height: max(0, content.height - viewport.height)
        )
    }

    func clamped(_ offset: CGPoint, axes: Axis.Set) -> CGPoint {
        let limit = maximumOffset
        return CGPoint(
            x: axes.contains(.horizontal) ? min(max(0, offset.x), limit.width) : 0,
            y: axes.contains(.vertical) ? min(max(0, offset.y), limit.height) : 0
        )
    }
}

// MARK: - Scroller style

/// Width that a legacy scroller takes from the content, 0 with overlay scrollers.
private var reservedScrollerWidth: CGFloat {
    #if os(macOS)
    MainActor.assumeIsolated {
        NSScroller.preferredScrollerStyle == .legacy
            ? NSScroller.scrollerWidth(for: .regular, scrollerStyle: .legacy)
            : 0
    }
    #else
    0
    #endif
}

// MARK: - ScrollViewBody

private struct ScrollViewBody<Content>: View where Content: View {
    var axes: Axis.Set
    var showsIndicators: Bool
    var content: Content

    @State private var offset: CGPoint = .zero
    @State private var metrics = ScrollMetrics()

    @Environment(\.scrollIndicatorVisibility) private var indicators
    @Environment(\.isScrollDisabled) private var isDisabled
    @Environment(\.isScrollClipDisabled) private var isClipDisabled
    @Environment(\.scrollContentMargins) private var contentMargins
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.scrollViewRegistry) private var registry
    @Environment(\.scrollViewParent) private var parent
    @Environment(\.scrollGeometryObservers) private var geometryObservers
    @State private var handle = ScrollViewHandle()
    @Environment(\.scrollOptions) private var options
    @State private var wheel = WheelState()

    /// Offset that shows `frame`, given in the coordinates of the content.
    private func offset(showing frame: CGRect, anchor: UnitPoint?) -> CGPoint {
        let current = metrics.clamped(offset, axes: axes)
        let viewport = metrics.viewport
        func along(_ low: CGFloat, _ length: CGFloat, _ visible: CGFloat, _ now: CGFloat, _ unit: CGFloat?) -> CGFloat {
            if let unit { return low + unit * length - unit * visible }
            // As little movement as needed.
            if low < now { return length > visible ? max(low, min(now, low + length - visible)) : low }
            if low + length > now + visible { return length > visible ? low : low + length - visible }
            return now
        }
        let target = CGPoint(
            x: along(frame.minX, frame.width, viewport.width, current.x, anchor?.x),
            y: along(frame.minY, frame.height, viewport.height, current.y, anchor?.y)
        )
        return metrics.clamped(target, axes: axes)
    }

    private func shows(_ visibility: ScrollIndicatorVisibility) -> Bool {
        switch visibility.role {
        case .automatic: showsIndicators
        case .visible: true
        case .hidden, .never: false
        }
    }

    var body: some View {
        // Opaque: the content must not show through a legacy scroller.
        let track = Color(.sRGB, white: colorScheme == .dark ? 0.17 : 0.93, opacity: 1)
        let thumb = Color.primary.opacity(0.35)
        let _ = register()
        ScrollLayout(
            axes: axes,
            offset: offset,
            scrollerWidth: reservedScrollerWidth,
            showsVertical: shows(indicators.vertical),
            showsHorizontal: shows(indicators.horizontal),
            metrics: metrics
        ) {
            scrollContent
                .environment(\.scrollContentMargins, EdgeInsets())
                .environment(\.containerMetrics, metrics)
                .padding(contentMargins)
            track
            Capsule().fill(thumb)
            track
            Capsule().fill(thumb)
        }
        .modifier(ScrollClip(disabled: isClipDisabled))
        .background(originReader)
        .onAppear { anchorStart() }
        .background(
            ScrollWheelReader { delta in
                guard !isDisabled else { return false }
                let old = metrics.clamped(offset, axes: axes)
                let new = metrics.clamped(CGPoint(x: old.x - delta.width, y: old.y - delta.height), axes: axes)
                guard new != old else { return false }
                offset = new
                scrolled()
                return true
            }
        )
    }

    /// Tells a reader, and the views that watch their visibility, where this scroll view is.
    private var originReader: some View {
        GeometryReader { geometry in
            let _ = (handle.origin = geometry.frame(in: .global).origin)
            let _ = (metrics.origin = handle.origin)
            Color.clear
        }
    }

    private var geometry: ScrollGeometry {
        ScrollGeometry(
            contentOffset: metrics.clamped(offset, axes: axes),
            contentSize: metrics.content,
            contentInsets: EdgeInsets(),
            containerSize: metrics.viewport
        )
    }

    private func move(to phase: ScrollPhase) {
        guard wheel.phase != phase else { return }
        let old = wheel.phase
        wheel.phase = phase
        for observer in options.phaseObservers {
            observer.changed(old, phase, geometry)
        }
    }

    /// The wheel moved the content: once it rests, the target behaviour chooses where it stays.
    private func scrolled() {
        guard options.behavior != nil || !options.phaseObservers.isEmpty else { return }
        if wheel.phase == .idle { wheel.start = metrics.clamped(offset, axes: axes) }
        move(to: .interacting)
        wheel.rest?.cancel()
        let rest = DispatchWorkItem {
            if let behavior = options.behavior {
                let current = metrics.clamped(offset, axes: axes)
                var target = ScrollTarget(rect: CGRect(origin: current, size: metrics.viewport), anchor: nil)
                let context = ScrollTargetBehaviorContext(
                    originalTarget: ScrollTarget(rect: CGRect(origin: wheel.start, size: metrics.viewport), anchor: nil),
                    velocity: .zero,
                    contentSize: metrics.content,
                    containerSize: metrics.viewport,
                    axes: axes,
                    targets: handle.items.map { $0.frame.offsetBy(dx: -handle.contentOrigin.x, dy: -handle.contentOrigin.y) }
                )
                behavior.updateTarget(&target, context: context)
                offset = metrics.clamped(target.rect.origin, axes: axes)
            }
            move(to: .idle)
        }
        wheel.rest = rest
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15, execute: rest)
    }

    /// The first offset asked by defaultScrollAnchor, once the sizes are known.
    private func anchorStart() {
        guard let anchor = options.initialAnchor, !wheel.anchored else { return }
        wheel.anchored = true
        DispatchQueue.main.async {
            let limit = metrics.maximumOffset
            offset = metrics.clamped(CGPoint(x: limit.width * anchor.x, y: limit.height * anchor.y), axes: axes)
        }
    }

    private func register() {
        guard let registry else { return }
        handle.parent = parent
        handle.scroll = { frame, anchor in
            offset = self.offset(showing: frame, anchor: anchor)
        }
        registry.register(handle)
    }

    @ViewBuilder
    private var scrollContent: some View {
        // the views with an id are the targets of view aligned scrolling
        if registry != nil || options.behavior != nil {
            VStack { content }
                .environment(\.scrollViewRegistry, registry ?? wheel.targets)
                .environment(\.scrollViewParent, handle)
                .background(GeometryReader { geometry in
                    let _ = (handle.contentOrigin = geometry.frame(in: .global).origin)
                    Color.clear
                })
                .onPreferenceChange(ScrollViewItemsKey.self) { [handle] items in handle.items = items }
        } else if !geometryObservers.isEmpty {
            VStack { content }
                .background(GeometryReader { geometry in
                    let _ = report(contentSize: geometry.size)
                    Color.clear
                })
        } else {
            VStack { content }
        }
    }

    /// Tells the observers of onScrollGeometryChange, after the layout pass.
    private func report(contentSize: CGSize) {
        let offset = offset
        DispatchQueue.main.async { [metrics, geometryObservers] in
            let geometry = ScrollGeometry(
                contentOffset: metrics.clamped(offset, axes: axes),
                contentSize: contentSize,
                contentInsets: EdgeInsets(),
                containerSize: metrics.viewport
            )
            for observer in geometryObservers {
                observer.changed(geometry)
            }
        }
    }
}

private final class WheelState {
    var phase = ScrollPhase.idle
    var start = CGPoint.zero
    var rest: DispatchWorkItem?
    var anchored = false
    let targets = ScrollViewRegistry()
}

// MARK: - ScrollLayout

/// Subviews: content, vertical track, vertical thumb, horizontal track, horizontal thumb.
private struct ScrollLayout: Layout {
    var axes: Axis.Set
    var offset: CGPoint
    var scrollerWidth: CGFloat
    var showsVertical: Bool
    var showsHorizontal: Bool
    var metrics: ScrollMetrics

    struct Measure {
        var content: CGSize
        var barWidth: CGFloat
        var barHeight: CGFloat
    }

    private func measure(_ proposal: ProposedViewSize, _ subview: LayoutSubview) -> Measure {
        var barWidth: CGFloat = 0
        var barHeight: CGFloat = 0
        var size = CGSize.zero
        metrics.container = CGSize(width: proposal.width ?? metrics.viewport.width, height: proposal.height ?? metrics.viewport.height)
        // A second pass is needed when the first shows that a scroller takes space.
        for _ in 0 ..< 3 {
            let inner = ProposedViewSize(
                width: axes.contains(.horizontal) ? nil : proposal.width.map { max(0, $0 - barWidth) },
                height: axes.contains(.vertical) ? nil : proposal.height.map { max(0, $0 - barHeight) }
            )
            size = subview.sizeThatFits(inner)
            let needsVertical = axes.contains(.vertical) && showsVertical
                && proposal.height.map { size.height > $0 - barHeight + 0.5 } ?? false
            let needsHorizontal = axes.contains(.horizontal) && showsHorizontal
                && proposal.width.map { size.width > $0 - barWidth + 0.5 } ?? false
            let width = needsVertical ? scrollerWidth : 0
            let height = needsHorizontal ? scrollerWidth : 0
            if width == barWidth, height == barHeight { break }
            barWidth = width
            barHeight = height
        }
        return Measure(content: size, barWidth: barWidth, barHeight: barHeight)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let first = subviews.first else { return .zero }
        let m = measure(proposal, first)
        let width = axes.contains(.horizontal) ? proposal.width : nil
        let height = axes.contains(.vertical) ? proposal.height : nil
        return CGSize(
            width: width ?? m.content.width + m.barWidth,
            height: height ?? m.content.height + m.barHeight
        )
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 5 else { return }
        let m = measure(ProposedViewSize(width: bounds.width, height: bounds.height), subviews[0])
        let viewport = CGSize(width: max(0, bounds.width - m.barWidth), height: max(0, bounds.height - m.barHeight))
        metrics.viewport = viewport
        metrics.content = m.content
        let current = metrics.clamped(offset, axes: axes)

        let centersX = !axes.contains(.horizontal) || axes.contains(.vertical)
        let centersY = !axes.contains(.vertical) || axes.contains(.horizontal)
        let x = centersX ? max(0, (viewport.width - m.content.width) / 2) : 0
        let y = centersY ? max(0, (viewport.height - m.content.height) / 2) : 0
        subviews[0].place(
            at: CGPoint(x: bounds.minX + x - current.x, y: bounds.minY + y - current.y),
            proposal: ProposedViewSize(width: m.content.width, height: m.content.height)
        )

        func put(_ index: Int, _ rect: CGRect) {
            subviews[index].place(at: rect.origin, proposal: ProposedViewSize(width: rect.width, height: rect.height))
        }
        let none = CGRect(origin: bounds.origin, size: .zero)

        if m.barWidth > 0 {
            let track = CGRect(x: bounds.maxX - m.barWidth, y: bounds.minY, width: m.barWidth, height: viewport.height)
            let length = max(20, track.height * viewport.height / max(m.content.height, 1))
            let fraction = current.y / max(1, m.content.height - viewport.height)
            put(1, track)
            put(2, CGRect(x: track.minX + 5, y: track.minY + 2 + (track.height - 4 - length) * fraction,
                          width: track.width - 10, height: length))
        } else {
            put(1, none)
            put(2, none)
        }
        if m.barHeight > 0 {
            let track = CGRect(x: bounds.minX, y: bounds.maxY - m.barHeight, width: viewport.width, height: m.barHeight)
            let length = max(20, track.width * viewport.width / max(m.content.width, 1))
            let fraction = current.x / max(1, m.content.width - viewport.width)
            put(3, track)
            put(4, CGRect(x: track.minX + 2 + (track.width - 4 - length) * fraction, y: track.minY + 5,
                          width: length, height: track.height - 10))
        } else {
            put(3, none)
            put(4, none)
        }
    }
}

// MARK: - Clipping

private struct ScrollClip: ViewModifier {
    var disabled: Bool

    func body(content: Content) -> some View {
        // A shape that reaches far outside clips nothing, and the view keeps one identity either way.
        content.clipShape(Rectangle().inset(by: disabled ? -100_000 : 0))
    }
}

private struct ScrollClipDisabledKey: EnvironmentKey {
    static var defaultValue: Bool { false }
}

extension EnvironmentValues {
    var isScrollClipDisabled: Bool {
        get { self[ScrollClipDisabledKey.self] }
        set { self[ScrollClipDisabledKey.self] = newValue }
    }
}

@available(SwiftUI_v5_0, *)
extension View {
    /// Sets whether scroll views in this view clip their content to their bounds.
    nonisolated public func scrollClipDisabled(_ disabled: Bool = true) -> some View {
        environment(\.isScrollClipDisabled, disabled)
    }
}
