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
    var _body: ModifierGesture<MapGesture<Content.Value, Content.Value>, Content>

    nonisolated public static func _makeGesture(
        gesture: _GraphValue<_ModifiersGesture<Content>>,
        inputs: _GestureInputs
    ) -> _GestureOutputs<Content.Value> {
        MapGesture<Content.Value, Content.Value>.makeDebuggableGesture(
            modifier: gesture[offset: { .of(&$0._body.modifier) }],
            inputs: inputs
        ) { inputs in
            Content.makeDebuggableGesture(
                gesture: gesture[offset: { .of(&$0._body.content) }],
                inputs: inputs
            )
        }
    }

    public typealias Body = Never
    public typealias Value = Content.Value
}

@available(*, unavailable)
extension _ModifiersGesture: Sendable {}

extension NSEvent.ModifierFlags {
    fileprivate init(_ modifiers: EventModifiers) {
        self.init()
        if modifiers.contains(.capsLock) { insert(.capsLock) }
        if modifiers.contains(.shift) { insert(.shift) }
        if modifiers.contains(.control) { insert(.control) }
        if modifiers.contains(.option) { insert(.option) }
        if modifiers.contains(.command) { insert(.command) }
        if modifiers.contains(.numericPad) { insert(.numericPad) }
    }
}

extension Gesture {
    /// The gesture fails unless the keys are held down.
    public func modifiers(_ modifiers: EventModifiers) -> _ModifiersGesture<Self> {
        let required = NSEvent.ModifierFlags(modifiers)
        return _ModifiersGesture(_body: mapPhase { phase in
            NSEvent.modifierFlags.isSuperset(of: required) ? phase : .failed
        })
    }
}
#endif
