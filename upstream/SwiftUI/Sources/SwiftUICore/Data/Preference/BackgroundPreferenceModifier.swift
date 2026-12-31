//
//  BackgroundPreferenceModifier.swift
//  SwiftUICore
//
//  A background made from a preference value of the view in front of it.
//  DesignLibrary draws the selection of its segmented controls so.

package import OpenAttributeGraphShims

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v1_0, *)
public struct _BackgroundPreferenceModifier<Key, Background>: ViewModifier, MultiViewModifier, PrimitiveViewModifier where Key: PreferenceKey, Background: View {
    public var transform: (Key.Value) -> Background

    public var alignment: Alignment

    public typealias Body = Never

    public init(alignment: Alignment, transform: @escaping (Key.Value) -> Background) {
        self.alignment = alignment
        self.transform = transform
    }

    nonisolated public static func _makeView(
        modifier: _GraphValue<Self>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        makeView(modifier: modifier, inputs: inputs, behind: true, body: body)
    }

    nonisolated static func makeView(
        modifier: _GraphValue<Self>,
        inputs: _ViewInputs,
        behind: Bool,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        var inputs = inputs
        let isAsked = inputs.preferences.contains(Key.self)
        inputs.preferences.add(Key.self)
        var outputs = makeSecondaryLayerView(
            secondaryLayer: { primary in
                Attribute(BackgroundFromPreference<Key, Background>(
                    modifier: modifier.value,
                    keyValue: .init(primary.preferences[Key.self])
                ))
            },
            alignment: modifier[offset: { .of(&$0.alignment) }].value,
            inputs: inputs,
            body: body,
            flipOrder: behind
        )
        // Nobody above asked for the key: it stops here.
        if !isAsked {
            outputs.preferences[Key.self] = nil
        }
        return outputs
    }
}

private struct BackgroundFromPreference<Key, Background>: Rule where Key: PreferenceKey, Background: View {
    @Attribute var modifier: _BackgroundPreferenceModifier<Key, Background>
    @OptionalAttribute var keyValue: Key.Value?

    var value: Background {
        modifier.transform(keyValue ?? Key.defaultValue)
    }
}

// MARK: - _OverlayPreferenceModifier

struct _OverlayPreferenceModifier<Key, Overlay>: ViewModifier, MultiViewModifier, PrimitiveViewModifier where Key: PreferenceKey, Overlay: View {
    var front: _BackgroundPreferenceModifier<Key, Overlay>

    nonisolated static func _makeView(
        modifier: _GraphValue<Self>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        _BackgroundPreferenceModifier.makeView(
            modifier: modifier[offset: { .of(&$0.front) }],
            inputs: inputs,
            behind: false,
            body: body
        )
    }
}

// MARK: - View + preference values

@available(SwiftUI_v1_0, *)
extension View {
    /// Puts a view made from the value of `key` behind this view.
    nonisolated public func backgroundPreferenceValue<Key, T>(
        _ key: Key.Type = Key.self,
        @ViewBuilder _ transform: @escaping (Key.Value) -> T
    ) -> some View where Key: PreferenceKey, T: View {
        modifier(_BackgroundPreferenceModifier<Key, T>(alignment: .center, transform: transform))
    }

    @_disfavoredOverload
    nonisolated public func backgroundPreferenceValue<Key, T>(
        _ key: Key.Type = Key.self,
        alignment: Alignment = .center,
        @ViewBuilder _ transform: @escaping (Key.Value) -> T
    ) -> some View where Key: PreferenceKey, T: View {
        modifier(_BackgroundPreferenceModifier<Key, T>(alignment: alignment, transform: transform))
    }

    /// Puts a view made from the value of `key` in front of this view.
    nonisolated public func overlayPreferenceValue<Key, T>(
        _ key: Key.Type = Key.self,
        @ViewBuilder _ transform: @escaping (Key.Value) -> T
    ) -> some View where Key: PreferenceKey, T: View {
        modifier(_OverlayPreferenceModifier<Key, T>(front: .init(alignment: .center, transform: transform)))
    }

    @_disfavoredOverload
    nonisolated public func overlayPreferenceValue<Key, T>(
        _ key: Key.Type = Key.self,
        alignment: Alignment = .center,
        @ViewBuilder _ transform: @escaping (Key.Value) -> T
    ) -> some View where Key: PreferenceKey, T: View {
        modifier(_OverlayPreferenceModifier<Key, T>(front: .init(alignment: alignment, transform: transform)))
    }
}
