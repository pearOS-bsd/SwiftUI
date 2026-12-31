//
//  Keyframes.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).  Keyframe tracks, KeyframeTimeline, keyframeAnimator and phaseAnimator.
//  The values were measured against Apple's SwiftUI on macOS 26.7.2 (tests/keyframes): cubic keyframes form a
//  Catmull-Rom spline over time, a linear neighbour gives its own velocity, a move starts from rest, and a spring
//  without a duration lasts its settling time for an epsilon of 0.0001.

public import Foundation
import OpenAttributeGraphShims
@_spi(ForSwiftUIOnly) @_spi(Private) @_spi(ForSwiftChartsOnly)
public import SwiftUICore

// MARK: - Segments

struct KeyframeSegment<Value> where Value: Animatable {
    enum Kind {
        case move
        case linear(UnitCurve)
        case cubic(startVelocity: Value?, endVelocity: Value?)
        case spring(Spring, startVelocity: Value?)
    }

    var to: Value
    var duration: TimeInterval?
    var kind: Kind
}

/// One segment with its start, length and velocities worked out.
private struct Solved<Value> where Value: Animatable {
    var from: Value.AnimatableData
    var to: Value.AnimatableData
    var start: TimeInterval
    var duration: TimeInterval
    var startVelocity: Value.AnimatableData = .zero
    var endVelocity: Value.AnimatableData = .zero
    var kind: KeyframeSegment<Value>.Kind

    func data(at time: TimeInterval) -> Value.AnimatableData {
        let local = time - start
        let s = local >= duration && duration > 0 ? 1 : local / duration
        switch kind {
        case .move:
            return to
        case let .linear(curve):
            var delta = to - from
            delta.scale(by: curve.value(at: s))
            return from + delta
        case .cubic:
            let s2 = s * s, s3 = s2 * s
            var a = from, b = startVelocity, c = to, d = endVelocity
            a.scale(by: 2 * s3 - 3 * s2 + 1)
            b.scale(by: (s3 - 2 * s2 + s) * duration)
            c.scale(by: -2 * s3 + 3 * s2)
            d.scale(by: (s3 - s2) * duration)
            return a + b + c + d
        case let .spring(spring, _):
            return from + spring.value(target: to - from, initialVelocity: startVelocity, time: min(local, duration))
        }
    }
}

private func scaled<Data: VectorArithmetic>(_ data: Data, by factor: Double) -> Data {
    var result = data
    result.scale(by: factor)
    return result
}

/// The animation of one value: its segments in order.
struct KeyframeCurve<Value> where Value: Animatable {
    private var solved: [Solved<Value>] = []
    private var initial: Value
    var duration: TimeInterval = 0

    init(_ segments: [KeyframeSegment<Value>], initialValue: Value, initialVelocity: Value?) {
        initial = initialValue
        var from = initialValue.animatableData
        var velocity = initialVelocity?.animatableData ?? .zero
        for (index, segment) in segments.enumerated() {
            var item = Solved<Value>(
                from: from, to: segment.to.animatableData, start: duration, duration: segment.duration ?? 0,
                kind: segment.kind
            )
            switch segment.kind {
            case .move:
                item.duration = 0
            case let .linear(curve):
                if item.duration > 0 {
                    let step = 1e-6
                    let delta = item.to - item.from
                    item.startVelocity = scaled(delta, by: curve.value(at: step) / step / item.duration)
                    item.endVelocity = scaled(delta, by: (1 - curve.value(at: 1 - step)) / step / item.duration)
                }
            case let .cubic(start, end):
                item.startVelocity = start?.animatableData ?? velocity
                if let end {
                    item.endVelocity = end.animatableData
                } else if index + 1 < segments.count {
                    let next = segments[index + 1]
                    let nextTo = next.to.animatableData
                    switch next.kind {
                    case let .cubic(nextStart, _):
                        let span = item.duration + (next.duration ?? 0)
                        item.endVelocity = nextStart?.animatableData
                            ?? (span > 0 ? scaled(nextTo - from, by: 1 / span) : .zero)
                    case let .linear(curve):
                        if let length = next.duration, length > 0 {
                            let step = 1e-6
                            item.endVelocity = scaled(nextTo - item.to, by: curve.value(at: step) / step / length)
                        }
                    case let .spring(_, nextStart):
                        item.endVelocity = nextStart?.animatableData ?? .zero
                    case .move:
                        break
                    }
                }
            case let .spring(spring, start):
                item.startVelocity = start?.animatableData ?? velocity
                let target = item.to - item.from
                item.duration = segment.duration
                    ?? spring.settlingDuration(target: target, initialVelocity: item.startVelocity, epsilon: 0.0001)
                item.endVelocity = spring.velocity(
                    target: target, initialVelocity: item.startVelocity, time: item.duration
                )
            }
            solved.append(item)
            duration += item.duration
            // a spring cut short ends where it is, not on its target
            if case .spring = item.kind {
                from = item.data(at: item.start + item.duration)
            } else {
                from = item.to
            }
            velocity = item.endVelocity
        }
    }

    func value(time: TimeInterval) -> Value {
        guard let last = solved.last else { return initial }
        var result = initial
        if let item = solved.first(where: { time <= $0.start + $0.duration }) {
            result.animatableData = item.data(at: max(time, item.start))
        } else {
            result.animatableData = last.duration > 0 ? last.data(at: last.start + last.duration) : last.data(at: time)
        }
        return result
    }
}

// MARK: - Resolved content

@available(SwiftUI_v5_0, *)
public struct _ResolvedKeyframeTrackContent<Value> where Value: Animatable {
    var segments: [KeyframeSegment<Value>] = []
}

@available(*, unavailable)
extension _ResolvedKeyframeTrackContent: Sendable {}

@available(SwiftUI_v5_0, *)
public struct _ResolvedKeyframes<Value> {
    struct Track {
        var duration: TimeInterval
        var apply: (inout Value, TimeInterval) -> Void
    }

    var tracks: [Track] = []
}

@available(*, unavailable)
extension _ResolvedKeyframes: Sendable {}

// MARK: - Protocols

@available(SwiftUI_v5_0, *)
public protocol KeyframeTrackContent<Value> {
    associatedtype Value: Animatable = Self.Body.Value
    associatedtype Body: KeyframeTrackContent
    @KeyframeTrackContentBuilder<Self.Value> var body: Self.Body { get }
    func _resolve(into resolved: inout _ResolvedKeyframeTrackContent<Self.Value>)
}

@available(SwiftUI_v5_0, *)
extension KeyframeTrackContent where Self.Value == Self.Body.Value {
    public func _resolve(into resolved: inout _ResolvedKeyframeTrackContent<Self.Value>) {
        body._resolve(into: &resolved)
    }
}

@available(SwiftUI_v5_0, *)
public protocol Keyframes<Value> {
    associatedtype Value = Self.Body.Value
    associatedtype Body: Keyframes
    @KeyframesBuilder<Self.Value> var body: Self.Body { get }
    func _resolve(into resolved: inout _ResolvedKeyframes<Self.Value>, initialValue: Self.Value, initialVelocity: Self.Value?)
}

@available(SwiftUI_v5_0, *)
extension Keyframes where Self.Value == Self.Body.Value {
    public func _resolve(into resolved: inout _ResolvedKeyframes<Self.Value>, initialValue: Self.Value, initialVelocity: Self.Value?) {
        body._resolve(into: &resolved, initialValue: initialValue, initialVelocity: initialVelocity)
    }
}

@available(SwiftUI_v5_0, *)
extension Never: Keyframes {
    public func _resolve(into resolved: inout _ResolvedKeyframes<Never>, initialValue: Never, initialVelocity: Never?) {}
}

/// The body of a type that is its own body.  (With a `return`, the builder of the requirement is not applied.)
private func noBody<T>(_ name: String) -> T {
    fatalError("\(name) has no body")
}

// MARK: - Keyframes

@available(SwiftUI_v5_0, *)
public struct LinearKeyframe<Value>: KeyframeTrackContent where Value: Animatable {
    var segment: KeyframeSegment<Value>

    public init(_ to: Value, duration: TimeInterval, timingCurve: UnitCurve = .linear) {
        segment = KeyframeSegment(to: to, duration: duration, kind: .linear(timingCurve))
    }

    public var body: LinearKeyframe<Value> { return noBody("LinearKeyframe") }

    public func _resolve(into resolved: inout _ResolvedKeyframeTrackContent<Value>) {
        resolved.segments.append(segment)
    }
}

@available(SwiftUI_v5_0, *)
public struct CubicKeyframe<Value>: KeyframeTrackContent where Value: Animatable {
    var segment: KeyframeSegment<Value>

    public init(_ to: Value, duration: TimeInterval, startVelocity: Value? = nil, endVelocity: Value? = nil) {
        segment = KeyframeSegment(
            to: to, duration: duration, kind: .cubic(startVelocity: startVelocity, endVelocity: endVelocity)
        )
    }

    public var body: CubicKeyframe<Value> { return noBody("CubicKeyframe") }

    public func _resolve(into resolved: inout _ResolvedKeyframeTrackContent<Value>) {
        resolved.segments.append(segment)
    }
}

@available(SwiftUI_v5_0, *)
public struct SpringKeyframe<Value>: KeyframeTrackContent where Value: Animatable {
    var segment: KeyframeSegment<Value>

    public init(_ to: Value, duration: TimeInterval? = nil, spring: Spring = Spring(), startVelocity: Value? = nil) {
        segment = KeyframeSegment(to: to, duration: duration, kind: .spring(spring, startVelocity: startVelocity))
    }

    public var body: SpringKeyframe<Value> { return noBody("SpringKeyframe") }

    public func _resolve(into resolved: inout _ResolvedKeyframeTrackContent<Value>) {
        resolved.segments.append(segment)
    }
}

@available(SwiftUI_v5_0, *)
public struct MoveKeyframe<Value>: KeyframeTrackContent where Value: Animatable {
    var segment: KeyframeSegment<Value>

    public init(_ to: Value) {
        segment = KeyframeSegment(to: to, duration: nil, kind: .move)
    }

    public var body: MoveKeyframe<Value> { return noBody("MoveKeyframe") }

    public func _resolve(into resolved: inout _ResolvedKeyframeTrackContent<Value>) {
        resolved.segments.append(segment)
    }
}

// MARK: - KeyframeTrack

@available(SwiftUI_v5_0, *)
public struct KeyframeTrack<Root, Value, Content>: Keyframes where Value == Content.Value, Content: KeyframeTrackContent {
    var keyPath: WritableKeyPath<Root, Value>
    var content: Content

    public init(@KeyframeTrackContentBuilder<Root> content: () -> Content) where Root == Value {
        keyPath = \Root.self
        self.content = content()
    }

    public init(_ keyPath: WritableKeyPath<Root, Value>, @KeyframeTrackContentBuilder<Value> content: () -> Content) {
        self.keyPath = keyPath
        self.content = content()
    }

    public var body: Never { return noBody("KeyframeTrack") }

    public func _resolve(into resolved: inout _ResolvedKeyframes<Root>, initialValue: Root, initialVelocity: Root?) {
        var track = _ResolvedKeyframeTrackContent<Value>()
        content._resolve(into: &track)
        let keyPath = keyPath
        let curve = KeyframeCurve(
            track.segments,
            initialValue: initialValue[keyPath: keyPath],
            initialVelocity: initialVelocity?[keyPath: keyPath]
        )
        resolved.tracks.append(.init(duration: curve.duration) { root, time in
            root[keyPath: keyPath] = curve.value(time: time)
        })
    }
}

@available(*, unavailable)
extension KeyframeTrack: Sendable {}

// MARK: - Builders

/// Two parts of a track, one after the other.
@available(SwiftUI_v5_0, *)
struct KeyframeSequence<Value>: KeyframeTrackContent where Value: Animatable {
    var segments: [KeyframeSegment<Value>]

    var body: KeyframeSequence<Value> { return noBody("KeyframeSequence") }

    func _resolve(into resolved: inout _ResolvedKeyframeTrackContent<Value>) {
        resolved.segments += segments
    }

    init(_ parts: [any KeyframeTrackContent<Value>]) {
        var resolved = _ResolvedKeyframeTrackContent<Value>()
        for part in parts {
            part._resolve(into: &resolved)
        }
        segments = resolved.segments
    }
}

/// Tracks side by side.
@available(SwiftUI_v5_0, *)
struct KeyframeGroup<Value>: Keyframes {
    var parts: [any Keyframes<Value>]

    var body: Never { return noBody("KeyframeGroup") }

    func _resolve(into resolved: inout _ResolvedKeyframes<Value>, initialValue: Value, initialVelocity: Value?) {
        for part in parts {
            part._resolve(into: &resolved, initialValue: initialValue, initialVelocity: initialVelocity)
        }
    }
}

@available(SwiftUI_v5_0, *)
@resultBuilder
public struct KeyframeTrackContentBuilder<Value> where Value: Animatable {
    public static func buildExpression<K>(_ expression: K) -> K where Value == K.Value, K: KeyframeTrackContent {
        expression
    }

    public static func buildArray(_ components: [some KeyframeTrackContent<Value>]) -> some KeyframeTrackContent<Value> {
        KeyframeSequence<Value>(components)
    }

    public static func buildEither<First, Second>(
        first component: First
    ) -> KeyframeTrackContentBuilder<Value>.Conditional<Value, First, Second>
    where Value == First.Value, First: KeyframeTrackContent, Second: KeyframeTrackContent, First.Value == Second.Value {
        .init(storage: .first(component))
    }

    public static func buildEither<First, Second>(
        second component: Second
    ) -> KeyframeTrackContentBuilder<Value>.Conditional<Value, First, Second>
    where Value == First.Value, First: KeyframeTrackContent, Second: KeyframeTrackContent, First.Value == Second.Value {
        .init(storage: .second(component))
    }

    public static func buildPartialBlock<K>(first: K) -> K where Value == K.Value, K: KeyframeTrackContent {
        first
    }

    public static func buildPartialBlock(
        accumulated: some KeyframeTrackContent<Value>,
        next: some KeyframeTrackContent<Value>
    ) -> some KeyframeTrackContent<Value> {
        KeyframeSequence<Value>([accumulated, next])
    }

    public static func buildBlock() -> some KeyframeTrackContent<Value> {
        KeyframeSequence<Value>([])
    }
}

@available(*, unavailable)
extension KeyframeTrackContentBuilder: Sendable {}

@available(SwiftUI_v5_0, *)
extension KeyframeTrackContentBuilder {
    public struct Conditional<ConditionalValue, First, Second>: KeyframeTrackContent
    where ConditionalValue == First.Value, First: KeyframeTrackContent, Second: KeyframeTrackContent,
          First.Value == Second.Value {
        public typealias Value = ConditionalValue

        enum Storage {
            case first(First)
            case second(Second)
        }

        var storage: Storage

        public var body: Conditional<ConditionalValue, First, Second> { return noBody("Conditional") }

        public func _resolve(into resolved: inout _ResolvedKeyframeTrackContent<ConditionalValue>) {
            switch storage {
            case let .first(content): content._resolve(into: &resolved)
            case let .second(content): content._resolve(into: &resolved)
            }
        }
    }
}

@available(SwiftUI_v5_0, *)
@resultBuilder
public struct KeyframesBuilder<Value> {
    public static func buildExpression<K>(_ expression: K) -> K where Value == K.Value, K: KeyframeTrackContent {
        expression
    }

    public static func buildArray(_ components: [some KeyframeTrackContent<Value>]) -> some KeyframeTrackContent<Value> {
        KeyframeSequence<Value>(components)
    }

    public static func buildEither<First, Second>(
        first component: First
    ) -> KeyframeTrackContentBuilder<Value>.Conditional<Value, First, Second>
    where Value == First.Value, First: KeyframeTrackContent, Second: KeyframeTrackContent, First.Value == Second.Value {
        .init(storage: .first(component))
    }

    public static func buildEither<First, Second>(
        second component: Second
    ) -> KeyframeTrackContentBuilder<Value>.Conditional<Value, First, Second>
    where Value == First.Value, First: KeyframeTrackContent, Second: KeyframeTrackContent, First.Value == Second.Value {
        .init(storage: .second(component))
    }

    public static func buildPartialBlock<K>(first: K) -> K where Value == K.Value, K: KeyframeTrackContent {
        first
    }

    public static func buildPartialBlock(
        accumulated: some KeyframeTrackContent<Value>,
        next: some KeyframeTrackContent<Value>
    ) -> some KeyframeTrackContent<Value> {
        KeyframeSequence<Value>([accumulated, next])
    }

    public static func buildBlock() -> some KeyframeTrackContent<Value> where Value: Animatable {
        KeyframeSequence<Value>([])
    }

    public static func buildFinalResult<Content>(_ component: Content) -> KeyframeTrack<Value, Value, Content>
    where Value == Content.Value, Content: KeyframeTrackContent {
        KeyframeTrack<Value, Value, Content> { component }
    }

    public static func buildExpression<Content>(_ expression: Content) -> Content
    where Value == Content.Value, Content: Keyframes {
        expression
    }

    public static func buildPartialBlock<Content>(first: Content) -> Content
    where Value == Content.Value, Content: Keyframes {
        first
    }

    public static func buildPartialBlock(
        accumulated: some Keyframes<Value>,
        next: some Keyframes<Value>
    ) -> some Keyframes<Value> {
        KeyframeGroup<Value>(parts: [accumulated, next])
    }

    public static func buildBlock() -> some Keyframes<Value> {
        KeyframeGroup<Value>(parts: [])
    }

    public static func buildFinalResult<Content>(_ component: Content) -> Content
    where Value == Content.Value, Content: Keyframes {
        component
    }
}

@available(*, unavailable)
extension KeyframesBuilder: Sendable {}

// MARK: - KeyframeTimeline

@available(SwiftUI_v5_0, *)
public struct KeyframeTimeline<Value> {
    private var initialValue: Value
    private var resolved = _ResolvedKeyframes<Value>()

    public init(initialValue: Value, @KeyframesBuilder<Value> content: () -> some Keyframes<Value>) {
        self.init(initialValue: initialValue, keyframes: content())
    }

    init(initialValue: Value, keyframes: some Keyframes<Value>) {
        self.initialValue = initialValue
        keyframes._resolve(into: &resolved, initialValue: initialValue, initialVelocity: nil)
    }

    public var duration: TimeInterval {
        resolved.tracks.map(\.duration).max() ?? 0
    }

    public func value(time: Double) -> Value {
        var value = initialValue
        for track in resolved.tracks {
            track.apply(&value, time)
        }
        return value
    }

    public func value(progress: Double) -> Value {
        value(time: progress * duration)
    }
}

@available(*, unavailable)
extension KeyframeTimeline: Sendable {}

// MARK: - KeyframeAnimator

private struct KeyframeRun<Value> {
    var timeline: KeyframeTimeline<Value>
    var start: Date
}

@available(SwiftUI_v5_0, *)
private struct KeyframeDriver<Value, KeyframePath, Content>: View
where Value == KeyframePath.Value, KeyframePath: Keyframes, Content: View {
    var initialValue: Value
    var trigger: AnyEquatableTrigger?
    var repeating: Bool
    var content: (Value) -> Content
    var keyframes: (Value) -> KeyframePath

    @State private var run: KeyframeRun<Value>?
    @State private var resting: Value?

    private func begin(from value: Value) {
        let timeline = KeyframeTimeline(initialValue: value, keyframes: keyframes(value))
        run = KeyframeRun(timeline: timeline, start: Date())
    }

    private func value(at date: Date) -> Value {
        guard let run else { return resting ?? initialValue }
        var time = max(0, date.timeIntervalSince(run.start))
        let duration = run.timeline.duration
        if repeating, duration > 0 {
            time = time.truncatingRemainder(dividingBy: duration)
        }
        return run.timeline.value(time: min(time, duration))
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: nil, paused: run == nil)) { context in
            content(value(at: context.date))
        }
        .onAppear {
            if trigger == nil, repeating { begin(from: initialValue) }
        }
        .onChange(of: trigger) {
            guard trigger != nil else { return }
            begin(from: value(at: Date()))
        }
        .task(id: run?.start) {
            guard let current = run, !repeating else { return }
            let duration = current.timeline.duration
            try? await Task.sleep(nanoseconds: UInt64(max(0, duration) * 1_000_000_000))
            guard !Task.isCancelled else { return }
            resting = current.timeline.value(time: duration)
            run = nil
        }
    }
}

struct AnyEquatableTrigger: Equatable {
    var value: Any
    var isEqual: (Any) -> Bool

    init<T: Equatable>(_ value: T) {
        self.value = value
        isEqual = { ($0 as? T) == value }
    }

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.isEqual(rhs.value)
    }
}

@available(SwiftUI_v5_0, *)
public struct KeyframeAnimator<Value, KeyframePath, Content>: View
where Value == KeyframePath.Value, KeyframePath: Keyframes, Content: View {
    private var driver: KeyframeDriver<Value, KeyframePath, Content>

    public init(
        initialValue: Value,
        trigger: some Equatable,
        @ViewBuilder content: @escaping (Value) -> Content,
        @KeyframesBuilder<Value> keyframes: @escaping (Value) -> KeyframePath
    ) {
        driver = KeyframeDriver(
            initialValue: initialValue, trigger: AnyEquatableTrigger(trigger), repeating: false,
            content: content, keyframes: keyframes
        )
    }

    public init(
        initialValue: Value,
        repeating: Bool = true,
        @ViewBuilder content: @escaping (Value) -> Content,
        @KeyframesBuilder<Value> keyframes: @escaping (Value) -> KeyframePath
    ) {
        driver = KeyframeDriver(
            initialValue: initialValue, trigger: nil, repeating: repeating, content: content, keyframes: keyframes
        )
    }

    public var body: some View { driver }
}

@available(*, unavailable)
extension KeyframeAnimator: Sendable {}

@available(SwiftUI_v5_0, *)
extension View {
    nonisolated public func keyframeAnimator<Value>(
        initialValue: Value,
        trigger: some Equatable,
        @ViewBuilder content: @escaping @Sendable (PlaceholderContentView<Self>, Value) -> some View,
        @KeyframesBuilder<Value> keyframes: @escaping (Value) -> some Keyframes<Value>
    ) -> some View {
        modifier(PlaceholderContentView<Self>.withPlaceholderContent { placeholder in
            KeyframeAnimator(
                initialValue: initialValue, trigger: trigger,
                content: { content(placeholder, $0) }, keyframes: keyframes
            )
        })
    }

    nonisolated public func keyframeAnimator<Value>(
        initialValue: Value,
        repeating: Bool = true,
        @ViewBuilder content: @escaping @Sendable (PlaceholderContentView<Self>, Value) -> some View,
        @KeyframesBuilder<Value> keyframes: @escaping (Value) -> some Keyframes<Value>
    ) -> some View {
        modifier(PlaceholderContentView<Self>.withPlaceholderContent { placeholder in
            KeyframeAnimator(
                initialValue: initialValue, repeating: repeating,
                content: { content(placeholder, $0) }, keyframes: keyframes
            )
        })
    }
}

// MARK: - Phase animator

/// How long an animation takes, asked from the animation itself (at most 10 seconds).
private func length(of animation: Animation) -> TimeInterval {
    var context = AnimationContext<Double>(environment: Optional<Attribute<EnvironmentValues>>.none)
    var time = 0.0
    while time < 10, animation.animate(value: 1.0, time: time, context: &context) != nil {
        time += 1.0 / 60
    }
    return time
}

@available(SwiftUI_v5_0, *)
private struct PhaseDriver<Phase, Content>: View where Phase: Equatable, Content: View {
    var phases: [Phase]
    var trigger: AnyEquatableTrigger?
    var content: (Phase) -> Content
    var animation: (Phase) -> Animation?

    @State private var index = 0
    @State private var runs = 0

    /// Animates to the phase and waits for the animation to end.
    private func go(to next: Int) async {
        let chosen = animation(phases[next])
        withAnimation(chosen) { index = next }
        let wait = chosen.map { length(of: $0) } ?? 0
        try? await Task.sleep(nanoseconds: UInt64(max(wait, 1.0 / 60) * 1_000_000_000))
    }

    var body: some View {
        content(phases[min(index, phases.count - 1)])
            .onChange(of: trigger) {
                runs += 1
            }
            .task(id: runs) {
                guard phases.count > 1 else { return }
                if trigger == nil {
                    // without a trigger the phases go round for ever
                    while !Task.isCancelled {
                        await go(to: (index + 1) % phases.count)
                    }
                } else if runs > 0 {
                    // one round, back to the first phase
                    for next in 1 ... phases.count where !Task.isCancelled {
                        await go(to: next % phases.count)
                    }
                }
            }
    }
}

@available(SwiftUI_v5_0, *)
extension View {
    nonisolated public func phaseAnimator<Phase>(
        _ phases: some Sequence<Phase>,
        trigger: some Equatable,
        @ViewBuilder content: @escaping (PlaceholderContentView<Self>, Phase) -> some View,
        animation: @escaping (Phase) -> Animation? = { _ in .default }
    ) -> some View where Phase: Equatable {
        let phases = Array(phases)
        precondition(!phases.isEmpty, "phaseAnimator needs at least one phase")
        return modifier(PlaceholderContentView<Self>.withPlaceholderContent { placeholder in
            PhaseDriver(
                phases: phases, trigger: AnyEquatableTrigger(trigger),
                content: { content(placeholder, $0) }, animation: animation
            )
        })
    }

    nonisolated public func phaseAnimator<Phase>(
        _ phases: some Sequence<Phase>,
        @ViewBuilder content: @escaping (PlaceholderContentView<Self>, Phase) -> some View,
        animation: @escaping (Phase) -> Animation? = { _ in .default }
    ) -> some View where Phase: Equatable {
        let phases = Array(phases)
        precondition(!phases.isEmpty, "phaseAnimator needs at least one phase")
        return modifier(PlaceholderContentView<Self>.withPlaceholderContent { placeholder in
            PhaseDriver(phases: phases, trigger: nil, content: { content(placeholder, $0) }, animation: animation)
        })
    }
}
