//
//  SequenceGesture.swift
//  SwiftUICore
//
//  Written for pearOS (BSD-2-Clause), after ExclusiveGesture.swift.  One gesture and then another.  Both see the events
//  from the start; the second one's value counts once the first has ended.

package import OpenAttributeGraphShims

@available(SwiftUI_v1_0, *)
extension Gesture {
    @inlinable
    public func sequenced<Other>(before other: Other) -> SequenceGesture<Self, Other> where Other: Gesture {
        SequenceGesture(self, other)
    }
}

@available(SwiftUI_v1_0, *)
@frozen
public struct SequenceGesture<First, Second>: PrimitiveGesture, Gesture where First: Gesture, Second: Gesture {
    @frozen
    public enum Value {
        case first(First.Value)
        case second(First.Value, Second.Value?)
    }

    public var first: First
    public var second: Second

    @inlinable
    public init(_ first: First, _ second: Second) {
        (self.first, self.second) = (first, second)
    }

    nonisolated public static func _makeGesture(
        gesture: _GraphValue<Self>,
        inputs: _GestureInputs
    ) -> _GestureOutputs<Value> {
        let outputs1 = First.makeDebuggableGesture(
            gesture: gesture[offset: { .of(&$0.first) }],
            inputs: inputs
        )
        let outputs2 = Second.makeDebuggableGesture(
            gesture: gesture[offset: { .of(&$0.second) }],
            inputs: inputs
        )
        let phase = Attribute(SequencePhase<First, Second>(
            phase1: outputs1.phase,
            phase2: outputs2.phase
        ))
        var outputs = _GestureOutputs(phase: phase)
        outputs.wrapDebugOutputs(
            Self.self,
            kind: .combiner,
            inputs: inputs,
            combiningOutputs: (outputs1, outputs2)
        )
        for key in inputs.preferences.keys {
            func project<K>(_ key: K.Type) where K: PreferenceKey {
                outputs[anyKey: key] = Attribute(SequencePreference<K>(
                    value1: .init(base: AnyOptionalAttribute(outputs1[anyKey: key])),
                    value2: .init(base: AnyOptionalAttribute(outputs2[anyKey: key]))
                )).identifier
            }
            project(key)
        }
        return outputs
    }
}

@available(*, unavailable)
extension SequenceGesture: Sendable {}

@available(SwiftUI_v1_0, *)
extension SequenceGesture: PrimitiveDebuggableGesture {}

@available(SwiftUI_v1_0, *)
extension SequenceGesture.Value: Sendable where First.Value: Sendable, Second.Value: Sendable {}

@available(SwiftUI_v1_0, *)
extension SequenceGesture.Value: Equatable where First.Value: Equatable, Second.Value: Equatable {}

private struct SequencePreference<Key>: Rule where Key: PreferenceKey {
    @OptionalAttribute var value1: Key.Value?
    @OptionalAttribute var value2: Key.Value?

    typealias Value = Key.Value

    var value: Value {
        guard var result = value1 else {
            return value2 ?? Key.defaultValue
        }
        if let value2 {
            Key.reduce(value: &result) { value2 }
        }
        return result
    }
}

private struct SequencePhase<First, Second>: Rule where First: Gesture, Second: Gesture {
    @Attribute var phase1: GesturePhase<First.Value>
    @Attribute var phase2: GesturePhase<Second.Value>

    typealias Value = GesturePhase<SequenceGesture<First, Second>.Value>

    var value: Value {
        switch phase1 {
        case let .possible(value1):
            return .possible(value1.map { .first($0) })
        case let .active(value1):
            return .active(.first(value1))
        case .failed:
            return .failed
        case let .ended(value1):
            switch phase2 {
            case let .possible(value2): return .possible(.second(value1, value2))
            case let .active(value2): return .active(.second(value1, value2))
            case let .ended(value2): return .ended(.second(value1, value2))
            case .failed: return .failed
            }
        }
    }
}
