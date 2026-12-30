//
//  CalculatorNames.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).  Names that Apple's applications import: accessibility attributes, shortcuts of
//  picker options, modifier keys.

#if os(macOS)

public import Accessibility
import AppKit
@_spi(ForSwiftUIOnly) @_spi(Private)
public import SwiftUICore

// MARK: - Solarium

@available(SwiftUI_v6_0, *)
extension Solarium {
    /// The Liquid Glass design: on unless the preference turns it off.
    public static var isEnabled: Bool {
        !UserDefaults.standard.bool(forKey: "com.apple.SwiftUI.DisableSolarium")
    }
}

// MARK: - Custom content and attributes for accessibility

@available(SwiftUI_v3_0, *)
extension ModifiedContent where Modifier == AccessibilityAttachmentModifier {
    private func customContent(
        _ key: AccessibilityCustomContentKey,
        _ value: Text,
        _ importance: AXCustomContent.Importance
    ) -> Self {
        modifier.storage.value.properties.customContentList.append(
            AccessibilityCustomContentEntry(key, value: value, importance: importance)
        )
        return self
    }

    nonisolated public func accessibilityCustomContent(
        _ label: Text, _ value: Text, importance: AXCustomContent.Importance = .default
    ) -> ModifiedContent<Content, Modifier> {
        customContent(AccessibilityCustomContentKey(label, id: "\(label)"), value, importance)
    }

    nonisolated public func accessibilityCustomContent(
        _ labelKey: LocalizedStringKey, _ value: Text, importance: AXCustomContent.Importance = .default
    ) -> ModifiedContent<Content, Modifier> {
        customContent(AccessibilityCustomContentKey(labelKey), value, importance)
    }

    nonisolated public func accessibilityCustomAttribute(
        _ name: String, value: String
    ) -> ModifiedContent<Content, Modifier> {
        attribute(name, .string(value))
    }

    nonisolated public func accessibilityCustomAttribute(
        _ name: String, value: NSObject
    ) -> ModifiedContent<Content, Modifier> {
        attribute(name, .object(value))
    }

    private func attribute(_ name: String, _ value: AccessibilityCustomAttributes.Value) -> Self {
        var attributes = modifier.storage.value.properties.customAttributes ?? AccessibilityCustomAttributes()
        attributes[name] = value
        modifier.storage.value.properties.customAttributes = attributes
        return self
    }
}

@available(SwiftUI_v3_0, *)
extension View {
    nonisolated public func accessibilityCustomContent(
        _ label: Text, _ value: Text, importance: AXCustomContent.Importance = .default
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        accessibility().accessibilityCustomContent(label, value, importance: importance)
    }

    nonisolated public func accessibilityCustomContent(
        _ labelKey: LocalizedStringKey, _ value: Text, importance: AXCustomContent.Importance = .default
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        accessibility().accessibilityCustomContent(labelKey, value, importance: importance)
    }

    nonisolated public func accessibilityCustomAttribute(
        _ name: String, value: String
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        accessibility().accessibilityCustomAttribute(name, value: value)
    }

    nonisolated public func accessibilityCustomAttribute(
        _ name: String, value: NSObject
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        accessibility().accessibilityCustomAttribute(name, value: value)
    }
}

// MARK: - Keyboard shortcut of a picker option

@_spi(_)
@available(SwiftUI_v6_0, *)
public struct _KeyboardShortcutPickerContent<Content>: PickerContent where Content: PickerContent {
    public typealias SelectionValue = Content.SelectionValue
    public typealias Body = _KeyboardShortcutPickerContent<Content>

    var content: Content
    var key: KeyEquivalent
    var modifiers: EventModifiers

    public var _identifiedView: some View {
        content._identifiedView.keyboardShortcut(key, modifiers: modifiers)
    }

    public var body: _KeyboardShortcutPickerContent<Content> {
        return bodyError()
    }
}

@_spi(_)
@available(*, unavailable)
extension _KeyboardShortcutPickerContent: Sendable {}

@_spi(_)
@available(SwiftUI_v6_0, *)
extension PickerContent {
    nonisolated public func keyboardShortcut(
        _ key: KeyEquivalent, modifiers: EventModifiers = .command
    ) -> _KeyboardShortcutPickerContent<Self> {
        _KeyboardShortcutPickerContent(content: self, key: key, modifiers: modifiers)
    }
}

// MARK: - onModifierKeysChanged

private struct ModifierKeysModifier: ViewModifier {
    var mask: EventModifiers
    var initial: Bool
    var action: (EventModifiers, EventModifiers) -> Void

    @State private var monitor = ModifierKeysMonitor()

    func body(content: Content) -> some View {
        content
            .onAppear { monitor.start(mask: mask, initial: initial, action: action) }
            .onDisappear { monitor.stop() }
    }
}

@MainActor
private final class ModifierKeysMonitor {
    private var token: Any?
    private var last: EventModifiers = []

    static func keys(_ flags: NSEvent.ModifierFlags) -> EventModifiers {
        var keys: EventModifiers = []
        if flags.contains(.capsLock) { keys.insert(.capsLock) }
        if flags.contains(.shift) { keys.insert(.shift) }
        if flags.contains(.control) { keys.insert(.control) }
        if flags.contains(.option) { keys.insert(.option) }
        if flags.contains(.command) { keys.insert(.command) }
        if flags.contains(.numericPad) { keys.insert(.numericPad) }
        return keys
    }

    func start(mask: EventModifiers, initial: Bool, action: @escaping (EventModifiers, EventModifiers) -> Void) {
        stop()
        last = Self.keys(NSEvent.modifierFlags).intersection(mask)
        // Apple's does not report at the start that no key is down (tests/rest)
        if initial, !last.isEmpty {
            action(last, last)
        }
        token = NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            MainActor.assumeIsolated {
                guard let self else { return }
                let keys = Self.keys(event.modifierFlags).intersection(mask)
                if keys != self.last {
                    let old = self.last
                    self.last = keys
                    action(old, keys)
                }
            }
            return event
        }
    }

    func stop() {
        if let token {
            NSEvent.removeMonitor(token)
        }
        token = nil
    }
}

@available(SwiftUI_v6_0, *)
extension View {
    nonisolated public func onModifierKeysChanged(
        mask: EventModifiers = .all,
        initial: Bool = true,
        _ action: @escaping (EventModifiers, EventModifiers) -> Void
    ) -> some View {
        modifier(ModifierKeysModifier(mask: mask, initial: initial, action: action))
    }
}

#endif
