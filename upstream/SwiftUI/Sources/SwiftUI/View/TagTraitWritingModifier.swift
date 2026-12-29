//
//  TagTraitWritingModifier.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).  `View.tag(_:includeOptional:)` of the macOS 26 SDK is this modifier, emitted into
//  the application.

@_spi(ForSwiftUIOnly)
public import SwiftUICore

/// Writes the tag of a view, and of its optional form.
@available(SwiftUI_v7_0, *)
@frozen
public struct _TagTraitWritingModifier<TagValue>: ViewModifier where TagValue: Hashable {
    public let tag: TagValue
    public let includeOptional: Bool

    @_alwaysEmitIntoClient
    public init(tag: TagValue, includeOptional: Bool) {
        self.tag = tag
        self.includeOptional = includeOptional
    }

    public func body(content: Content) -> some View {
        content.tag(tag, includeOptional: includeOptional)
    }
}

@available(*, unavailable)
extension _TagTraitWritingModifier: Sendable {}
