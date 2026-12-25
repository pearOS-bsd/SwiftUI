//
//  EventBinding.swift
//  SwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete

// MARK: - EventBinding

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
public struct EventBinding: Equatable {
    package var responder: ResponderNode

    package init(responder: ResponderNode) {
        self.responder = responder
    }

    public static func == (lhs: EventBinding, rhs: EventBinding) -> Bool {
        lhs.responder === rhs.responder
    }
}

@_spi(ForSwiftUIOnly)
@available(*, unavailable)
extension EventBinding: Sendable {}
