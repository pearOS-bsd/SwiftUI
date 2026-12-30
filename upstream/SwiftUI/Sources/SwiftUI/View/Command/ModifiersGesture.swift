//
//  ModifiersGesture.swift
//  SwiftUI
//
//  Added for pearOS (BSD-2-Clause): a gesture that needs modifier keys held down.

#if os(macOS)
import AppKit
@_spi(ForSwiftUIOnly)
public import SwiftUICore

public struct _ModifiersGesture<Content>: PrimitiveGesture where Content: Gesture {
    var _body: _MapGesture<Content, Content.Value>

    nonisolated public static func _makeGesture(
        gesture: _GraphValue<_ModifiersGesture<Content>>,
        inputs: _GestureInputs
    ) -> _GestureOutputs<Content.Value> {
        _MapGesture<Content, Content.Value>.makeDebuggableGesture(
            gesture: gesture[offset: { .of(&$0._body) }],
            inputs: inputs
        )
    }

    public typealias Body = Never
    public typealias Value = Content.Value
}

@available(*, unavailable)
extension _ModifiersGesture: Sendable {}

extension Gesture {
    /// The gesture fails unless the keys are held down.
    public func modifiers(_ modifiers: EventModifiers) -> _ModifiersGesture<Self> {
        let required = NSEvent.ModifierFlags(modifiers)
        return _ModifiersGesture(_body: _MapGesture(_body: mapPhase { phase in
            NSEvent.modifierFlags.isSuperset(of: required) ? phase : .failed
        }))
    }
}
#endif
