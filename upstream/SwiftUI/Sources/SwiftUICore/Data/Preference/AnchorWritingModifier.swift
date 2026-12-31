//
//  AnchorWritingModifier.swift
//  SwiftUICore
//
//  `anchorPreference`: a preference value made from a geometry value of the view.

package import OpenAttributeGraphShims
package import OpenCoreGraphicsShims

// MARK: - View + anchorPreference

@available(SwiftUI_v1_0, *)
extension View {
    /// Sets a value for the specified preference key, the value is a
    /// function of a geometry value tied to the current coordinate
    /// space, allowing readers of the value to convert the geometry to
    /// their local coordinates.
    @inlinable
    nonisolated public func anchorPreference<A, K>(
        key _: K.Type = K.self,
        value: Anchor<A>.Source,
        transform: @escaping (Anchor<A>) -> K.Value
    ) -> some View where K: PreferenceKey {
        modifier(_AnchorWritingModifier<A, K>(anchor: value, transform: transform))
    }
}

// MARK: - _AnchorWritingModifier

@available(SwiftUI_v1_0, *)
@frozen
public struct _AnchorWritingModifier<AnchorValue, Key>: ViewModifier, MultiViewModifier, PrimitiveViewModifier where Key: PreferenceKey {
    public var anchor: Anchor<AnchorValue>.Source

    public var transform: (Anchor<AnchorValue>) -> Key.Value

    public typealias Body = Never

    @inlinable
    nonisolated public init(
        anchor: Anchor<AnchorValue>.Source,
        transform: @escaping (Anchor<AnchorValue>) -> Key.Value
    ) {
        self.anchor = anchor
        self.transform = transform
    }

    nonisolated public static func _makeView(
        modifier: _GraphValue<Self>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        var outputs = body(_Graph(), inputs)
        if inputs.needsGeometry {
            outputs.preferences.makePreferenceWriter(
                inputs: inputs.preferences,
                key: Key.self,
                value: Attribute(
                    AnchorWriter(
                        modifier: modifier.value,
                        position: inputs.animatedPosition(),
                        size: inputs.animatedCGSize(),
                        transform: inputs.transform
                    )
                )
            )
        }
        return outputs
    }
}

@available(*, unavailable)
extension _AnchorWritingModifier: Sendable {}

// MARK: - AnchorWriter

private struct AnchorWriter<A, K>: Rule, AsyncAttribute, CustomStringConvertible where K: PreferenceKey {
    @Attribute var modifier: _AnchorWritingModifier<A, K>
    @Attribute var position: ViewOrigin
    @Attribute var size: CGSize
    @Attribute var transform: ViewTransform

    var value: K.Value {
        let geometry = AnchorGeometry(
            position: $position,
            size: $size,
            transform: $transform
        )
        return modifier.transform(modifier.anchor.prepare(geometry: geometry))
    }

    var description: String {
        "AnchorWriter: \(K.readableName)"
    }
}
