//
//  PlatformViewModifiers.swift
//  SwiftUICore
//
//  View modifiers AppKit's own SwiftUI views use. Their signatures are those of
//  Apple's exports: AppKit's `body` types name the opaque return types.

#if canImport(Darwin)
public import Foundation

// MARK: - Solarium in compatibility apps

private struct AllowsSolariumInCompatibilityApps: ViewInput {
    static var defaultValue: Bool { false }
}

private struct EnableSolariumInCompatibilityApps: PrimitiveViewModifier, _GraphInputsModifier {
    static func _makeInputs(modifier _: _GraphValue<Self>, inputs: inout _GraphInputs) {
        inputs.allowsSolariumInCompatibilityApps = true
    }
}

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
extension _GraphInputs {
    public var allowsSolariumInCompatibilityApps: Bool {
        get { self[AllowsSolariumInCompatibilityApps.self] }
        set { self[AllowsSolariumInCompatibilityApps.self] = newValue }
    }
}

extension View {
    /// Lets this part of an app linked before the Solarium design use it.
    @_spi(ForSwiftUIOnly)
    @available(SwiftUI_v6_0, *)
    nonisolated public func enableSolariumInCompatibilityApps() -> some View {
        modifier(EnableSolariumInCompatibilityApps())
    }
}

// MARK: - materialEffect

extension View {
    /// Draws the material behind the view, inside each shape of the set.
    @_spi(ForSwiftUIOnly)
    @available(SwiftUI_v6_0, *)
    nonisolated public func materialEffect(_ material: Material, in shapes: _ShapeSet) -> some View {
        background {
            ForEach(shapes.elements, id: \.id) { element in
                element.shape.fill(material)
            }
        }
    }
}

// MARK: - attributedTextFormattingDefinition

private struct AttributedTextFormattingScopeKey: EnvironmentKey {
    static var defaultValue: (any AttributeScope.Type)? { nil }
}

extension EnvironmentValues {
    /// The attributes text editors below may format with.
    package var attributedTextFormattingScope: (any AttributeScope.Type)? {
        get { self[AttributedTextFormattingScopeKey.self] }
        set { self[AttributedTextFormattingScopeKey.self] = newValue }
    }
}

extension View {
    @_spi(ForSwiftUIOnly)
    @available(SwiftUI_v7_0, *)
    nonisolated public func attributedTextFormattingDefinition<Scope>(
        _ scope: Scope.Type
    ) -> some View where Scope: AttributeScope {
        environment(\.attributedTextFormattingScope, scope)
    }
}
#endif
