//
//  ToolbarContentModifier.swift
//  SwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 5EA62173B9FA1C0B8FA3C14985B8BFCE (SwiftUI)

import OpenAttributeGraphShims
@_spi(ForSwiftUIOnly)
import SwiftUICore

// MARK: - ToolbarContentModifier

@available(SwiftUI_v2_0, *)
@MainActor
@preconcurrency
protocol ToolbarContentModifier {
    associatedtype Body: ToolbarContent

    @ToolbarContentBuilder
    func body(content: Content) -> Body

    typealias Content = ToolbarModifier_Content<Self>

    @available(SwiftUI_v4_0, *)
    nonisolated static func _makeToolbar(
        content: _GraphValue<Self>,
        inputs: _ToolbarInputs,
        body: @escaping (_Graph, _ToolbarInputs) -> _ToolbarOutputs
    ) -> _ToolbarOutputs
}

// MARK: - PrimitiveToolbarContentModifier

@available(SwiftUI_v2_0, *)
protocol PrimitiveToolbarContentModifier: ToolbarContentModifier where Body == Never {}

@available(SwiftUI_v2_0, *)
extension ToolbarContentModifier {
    func toolbarBodyError() -> Never {
        fatalError("body() should not be called on \(Self.self).")
    }
}

@available(SwiftUI_v2_0, *)
extension ToolbarContentModifier where Body == Never {
    func body(content: Content) -> Never {
        toolbarBodyError()
    }
}

// MARK: - ToolbarContent + modifier

@available(SwiftUI_v2_0, *)
extension ToolbarContent {
    nonisolated func modifier<T>(_ modifier: T) -> ToolbarModifiedContent<Self, T> {
        ToolbarModifiedContent(content: self, modifier: modifier)
    }
}

// MARK: - ToolbarModifiedContent

@available(SwiftUI_v2_0, *)
struct ToolbarModifiedContent<Content, Modifier> {
    var content: Content
    var modifier: Modifier
}

@available(SwiftUI_v2_0, *)
extension ToolbarModifiedContent: PrimitiveToolbarContent, ToolbarContent
where Content: ToolbarContent, Modifier: ToolbarContentModifier {
    @available(SwiftUI_v4_0, *)
    nonisolated static func _makeToolbar(
        content: _GraphValue<Self>,
        inputs: _ToolbarInputs
    ) -> _ToolbarOutputs {
        Modifier._makeToolbar(
            content: content[offset: { .of(&$0.modifier) }],
            inputs: inputs
        ) { _, inputs in
            Content._makeToolbar(
                content: content[offset: { .of(&$0.content) }],
                inputs: inputs
            )
        }
    }
}

@available(SwiftUI_v2_0, *)
extension ToolbarModifiedContent: CustomizableToolbarContent
where Content: CustomizableToolbarContent, Modifier: ToolbarContentModifier {}

@available(SwiftUI_v2_0, *)
extension ToolbarModifiedContent: ToolbarContentModifier
where Content: ToolbarContentModifier, Modifier: ToolbarContentModifier {
    typealias Body = Never

    @available(SwiftUI_v4_0, *)
    nonisolated static func _makeToolbar(
        content: _GraphValue<Self>,
        inputs: _ToolbarInputs,
        body: @escaping (_Graph, _ToolbarInputs) -> _ToolbarOutputs
    ) -> _ToolbarOutputs {
        Modifier._makeToolbar(
            content: content[offset: { .of(&$0.modifier) }],
            inputs: inputs
        ) { _, inputs in
            Content._makeToolbar(
                content: content[offset: { .of(&$0.content) }],
                inputs: inputs,
                body: body
            )
        }
    }
}

// MARK: - ToolbarModifier_Content

@available(SwiftUI_v2_0, *)
struct ToolbarModifier_Content<Modifier>: PrimitiveToolbarContent, CustomizableToolbarContent
where Modifier: ToolbarContentModifier {
    private struct BodyInput: GraphInput {
        static var defaultValue: Stack<(_Graph, _ToolbarInputs) -> _ToolbarOutputs> {
            .empty
        }
    }

    @available(SwiftUI_v4_0, *)
    nonisolated static func _makeToolbar(
        content: _GraphValue<Self>,
        inputs: _ToolbarInputs
    ) -> _ToolbarOutputs {
        var inputs = inputs
        guard let body = inputs.base.popLast(BodyInput.self) else {
            return _ToolbarOutputs(preferences: .init(), nextImplicitID: inputs.implicitID)
        }
        return body(_Graph(), inputs)
    }
}
