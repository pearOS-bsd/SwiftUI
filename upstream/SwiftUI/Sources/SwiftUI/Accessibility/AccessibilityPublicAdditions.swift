//
//  AccessibilityPublicAdditions.swift
//  SwiftUI
//
//  pearOS: the label, value, hint and identifier modifiers that Mac applications import.

public import Foundation
public import SwiftUICore

// MARK: - View

@available(SwiftUI_v2_0, *)
extension View {
    nonisolated public func accessibilityLabel(_ label: Text) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        accessibility().accessibilityLabel(label)
    }

    nonisolated public func accessibilityLabel(
        _ labelKey: LocalizedStringKey
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        accessibility().accessibilityLabel(Text(labelKey))
    }

    @_disfavoredOverload
    nonisolated public func accessibilityLabel<S>(
        _ label: S
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> where S: StringProtocol {
        accessibility().accessibilityLabel(Text(label))
    }

    nonisolated public func accessibilityLabel(
        _ label: Text,
        isEnabled: Bool
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        accessibility().accessibilityLabel(label, isEnabled: isEnabled)
    }

    nonisolated public func accessibilityValue(
        _ valueDescription: Text
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        accessibility().accessibilityValue(valueDescription)
    }

    nonisolated public func accessibilityValue(
        _ valueKey: LocalizedStringKey
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        accessibility().accessibilityValue(Text(valueKey))
    }

    @_disfavoredOverload
    nonisolated public func accessibilityValue<S>(
        _ value: S
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> where S: StringProtocol {
        accessibility().accessibilityValue(Text(value))
    }

    nonisolated public func accessibilityValue(
        _ valueDescription: Text,
        isEnabled: Bool
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        accessibility().accessibilityValue(valueDescription, isEnabled: isEnabled)
    }

    nonisolated public func accessibilityHint(_ hint: Text) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        accessibility().accessibilityHint(hint)
    }

    nonisolated public func accessibilityHint(
        _ hintKey: LocalizedStringKey
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        accessibility().accessibilityHint(Text(hintKey))
    }

    @_disfavoredOverload
    nonisolated public func accessibilityHint<S>(
        _ hint: S
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> where S: StringProtocol {
        accessibility().accessibilityHint(Text(hint))
    }

    nonisolated public func accessibilityIdentifier(
        _ identifier: String
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        accessibility().accessibilityIdentifier(identifier)
    }

    nonisolated public func accessibility(label: Text) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        accessibility().accessibilityLabel(label)
    }

    nonisolated public func accessibility(identifier: String) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        accessibility().accessibilityIdentifier(identifier)
    }
}

// MARK: - ModifiedContent

@available(SwiftUI_v2_0, *)
extension ModifiedContent where Modifier == AccessibilityAttachmentModifier {
    nonisolated public func accessibilityLabel(_ label: Text) -> ModifiedContent<Content, Modifier> {
        accessibilityLabel(label, isEnabled: true)
    }

    nonisolated public func accessibilityLabel(_ labelKey: LocalizedStringKey) -> ModifiedContent<Content, Modifier> {
        accessibilityLabel(Text(labelKey), isEnabled: true)
    }

    @_disfavoredOverload
    nonisolated public func accessibilityLabel<S>(
        _ label: S
    ) -> ModifiedContent<Content, Modifier> where S: StringProtocol {
        accessibilityLabel(Text(label), isEnabled: true)
    }

    nonisolated public func accessibilityLabel(_ label: Text, isEnabled: Bool) -> ModifiedContent<Content, Modifier> {
        update(
            AccessibilityProperties.LabelKey.self,
            replacing: AccessibilityLabelStorage(texts: [label]),
            isEnabled: isEnabled
        )
    }

    nonisolated public func accessibilityValue(_ valueDescription: Text) -> ModifiedContent<Content, Modifier> {
        accessibilityValue(valueDescription, isEnabled: true)
    }

    nonisolated public func accessibilityValue(_ valueKey: LocalizedStringKey) -> ModifiedContent<Content, Modifier> {
        accessibilityValue(Text(valueKey), isEnabled: true)
    }

    nonisolated public func accessibilityValue(
        _ valueKey: LocalizedStringKey,
        isEnabled: Bool
    ) -> ModifiedContent<Content, Modifier> {
        accessibilityValue(Text(valueKey), isEnabled: isEnabled)
    }

    @_disfavoredOverload
    nonisolated public func accessibilityValue<S>(
        _ value: S
    ) -> ModifiedContent<Content, Modifier> where S: StringProtocol {
        accessibilityValue(Text(value), isEnabled: true)
    }

    nonisolated public func accessibilityValue(
        _ valueDescription: Text,
        isEnabled: Bool
    ) -> ModifiedContent<Content, Modifier> {
        update(
            AccessibilityProperties.ValueKey.self,
            replacing: AccessibilityValueStorage(description: valueDescription),
            isEnabled: isEnabled
        )
    }

    nonisolated public func accessibilityHint(_ hint: Text) -> ModifiedContent<Content, Modifier> {
        update(AccessibilityProperties.HintsKey.self, replacing: [hint])
    }

    nonisolated public func accessibilityHint(_ hintKey: LocalizedStringKey) -> ModifiedContent<Content, Modifier> {
        accessibilityHint(Text(hintKey))
    }

    @_disfavoredOverload
    nonisolated public func accessibilityHint<S>(
        _ hint: S
    ) -> ModifiedContent<Content, Modifier> where S: StringProtocol {
        accessibilityHint(Text(hint))
    }

    nonisolated public func accessibilityIdentifier(_ identifier: String) -> ModifiedContent<Content, Modifier> {
        update(AccessibilityProperties.IdentifierKey.self, replacing: AccessibilityIdentifierStorage(identifier))
    }
}

// MARK: - Input labels, sort priority, custom attribute

@available(SwiftUI_v2_0, *)
extension ModifiedContent where Modifier == AccessibilityAttachmentModifier {
    @_disfavoredOverload
    nonisolated public func accessibilityInputLabels<S>(
        _ inputLabels: [S]
    ) -> ModifiedContent<Content, Modifier> where S: StringProtocol {
        modifier.storage.value.properties.inputLabels = inputLabels.map { Text($0) }
        return self
    }

    nonisolated public func accessibilitySortPriority(_ sortPriority: Double) -> ModifiedContent<Content, Modifier> {
        modifier.storage.value.properties.sortPriority = sortPriority
        return self
    }

    nonisolated public func accessibilityCustomAttribute(
        _ name: String,
        value: Bool
    ) -> ModifiedContent<Content, Modifier> {
        var attributes = modifier.storage.value.properties.customAttributes ?? AccessibilityCustomAttributes()
        attributes[name] = .nsNumber(NSNumber(value: value))
        modifier.storage.value.properties.customAttributes = attributes
        return self
    }
}

@available(SwiftUI_v2_0, *)
extension View {
    @_disfavoredOverload
    nonisolated public func accessibilityInputLabels<S>(
        _ inputLabels: [S]
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> where S: StringProtocol {
        accessibility().accessibilityInputLabels(inputLabels)
    }

    nonisolated public func accessibilitySortPriority(
        _ sortPriority: Double
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        accessibility().accessibilitySortPriority(sortPriority)
    }

    nonisolated public func accessibilityCustomAttribute(
        _ name: String,
        value: Bool
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        accessibility().accessibilityCustomAttribute(name, value: value)
    }
}
