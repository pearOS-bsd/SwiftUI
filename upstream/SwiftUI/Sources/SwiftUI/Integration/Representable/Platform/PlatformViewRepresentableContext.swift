//
//  PlatformViewRepresentableContext.swift
//  SwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

@_spi(ForSwiftUIOnly)
import SwiftUICore

// MARK: - PlatformRepresentableContext

struct PlatformRepresentableContext<Content: PlatformViewRepresentable> {
    var values: RepresentableContextValues
    let coordinator: Content.Coordinator

    init(
        coordinator: Content.Coordinator,
        preferenceBridge: PreferenceBridge?,
        transaction: Transaction,
        environmentStorage: RepresentableContextValues.EnvironmentStorage
    ) {
        self.values = .init(
            preferenceBridge: preferenceBridge,
            transaction: transaction,
            environmentStorage: environmentStorage
        )
        self.coordinator = coordinator
    }

    @inlinable
    var environment: EnvironmentValues {
        values.environment
    }
}
