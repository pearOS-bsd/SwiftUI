//
//  RepresentableContextValues.swift
//  SwiftUICore

package import OpenAttributeGraphShims

// MARK: - RepresentableContextValues

public struct RepresentableContextValues {
    package static var current: RepresentableContextValues?

    package var preferenceBridge: PreferenceBridge?

    package var transaction: Transaction

    package var environmentStorage: EnvironmentStorage

    package enum EnvironmentStorage {
        case eager(EnvironmentValues)
        case lazy(Attribute<EnvironmentValues>, AnyRuleContext)
    }

    package init(preferenceBridge: PreferenceBridge?, transaction: Transaction, environmentStorage: EnvironmentStorage) {
        self.preferenceBridge = preferenceBridge
        self.transaction = transaction
        self.environmentStorage = environmentStorage
    }

    public var environment: EnvironmentValues {
        switch environmentStorage {
        case let .eager(environmentValues):
            environmentValues
        case let .lazy(attribute, anyRuleContext):
            Update.ensure { anyRuleContext[attribute] }
        }
    }

    package func asCurrent<V>(do action: () -> V) -> V {
        let old = Self.current
        Self.current = self
        defer { Self.current = old }
        return action()
    }
}
