//
//  NestedDynamicProperties.swift
//  SwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

@_spi(ForSwiftUIOnly)
public import SwiftUICore

// MARK: - NestedDynamicProperties

@_spi(Private)
@available(SwiftUI_v4_0, *)
@propertyWrapper
public struct NestedDynamicProperties<Content>: DynamicProperty {
    public var wrappedValue: Content

    public init(wrappedValue: Content) {
        self.wrappedValue = wrappedValue
    }

    public static func _makeProperty<V>(
        in buffer: inout _DynamicPropertyBuffer,
        container: _GraphValue<V>,
        fieldOffset: Int,
        inputs: inout _GraphInputs
    ) {
        buffer.addFields(
            DynamicPropertyCache.fields(of: Content.self),
            container: container,
            inputs: &inputs,
            baseOffset: fieldOffset
        )
    }
}

@_spi(Private)
@available(*, unavailable)
extension NestedDynamicProperties: Sendable {}
