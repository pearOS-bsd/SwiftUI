//
//  ArchivedView.swift
//  SwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete

public import Foundation

// MARK: - ArchivedViewDelegate

@_spi(Private)
@available(SwiftUI_v4_0, *)
public protocol ArchivedViewDelegate {
    mutating func resolveImage(uuid: UUID) throws -> Image.ResolvedUUID
}

// MARK: - AnyArchivedViewDelegate

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
open class AnyArchivedViewDelegate {
    package init() {
        _swiftUIEmptyStub()
    }

    @_spi(ForSwiftUIOnly)
    open func resolveImage(uuid: UUID) throws -> Image.ResolvedUUID {
        _swiftUIBaseClassAbstractMethod()
    }
}

@_spi(ForSwiftUIOnly)
@available(*, unavailable)
extension AnyArchivedViewDelegate: @unchecked Sendable {}
