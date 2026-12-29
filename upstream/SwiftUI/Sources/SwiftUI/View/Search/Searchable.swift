//
//  Searchable.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).  `View.searchable` for macOS: as Apple's, a search field item in the window's
//  toolbar.  Compared with Apple's in tests/search.  A toolbar that the program made itself is left alone.

#if os(macOS)

import AppKit
@_spi(ForSwiftUIOnly)
@_spi(Private)
public import SwiftUICore

// MARK: - SearchFieldPlacement

/// Where a search field goes.  On macOS all of them end up in the toolbar here.
@available(SwiftUI_v3_0, *)
public struct SearchFieldPlacement: Sendable {
    enum Role: Sendable {
        case automatic, toolbar, toolbarPrincipal, sidebar
    }

    var role: Role

    public static let automatic = SearchFieldPlacement(role: .automatic)
    public static let toolbar = SearchFieldPlacement(role: .toolbar)
    public static var toolbarPrincipal: SearchFieldPlacement { SearchFieldPlacement(role: .toolbarPrincipal) }
    public static var sidebar: SearchFieldPlacement { SearchFieldPlacement(role: .sidebar) }
}

// MARK: - View + searchable

@available(SwiftUI_v3_0, *)
extension View {
    nonisolated public func searchable(
        text: Binding<String>,
        placement: SearchFieldPlacement = .automatic,
        prompt: Text? = nil
    ) -> some View {
        modifier(SearchModifier(text: text, prompt: prompt))
    }

    nonisolated public func searchable(
        text: Binding<String>,
        placement: SearchFieldPlacement = .automatic,
        prompt: LocalizedStringKey
    ) -> some View {
        modifier(SearchModifier(text: text, prompt: Text(prompt)))
    }

    @_disfavoredOverload
    nonisolated public func searchable<S>(
        text: Binding<String>,
        placement: SearchFieldPlacement = .automatic,
        prompt: S
    ) -> some View where S: StringProtocol {
        modifier(SearchModifier(text: text, prompt: Text(prompt)))
    }
}

// MARK: - SearchModifier

private struct SearchModifier: ViewModifier {
    @Binding var text: String
    var prompt: Text?
    @Environment(\.triggerSubmission) private var submit

    func body(content: Content) -> some View {
        content.transformEnvironment(\.self) { environment in
            environment.setSearch(active: !text.isEmpty) { [binding = $text] in binding.wrappedValue = "" }
        }
        .background(
            PlatformItemListReader(flags: AllPlatformItemListFlags.self) { promptList in
                SearchHost(text: $text, prompt: promptList.items.first?.text?.string, submit: submit)
            } source: {
                prompt
            }
        )
    }
}

// MARK: - SearchHost

private struct SearchHost: NSViewRepresentable {
    var text: Binding<String>
    var prompt: String?
    var submit: TriggerSubmitAction?

    @MainActor
    final class Coordinator: NSObject, NSToolbarDelegate, NSSearchFieldDelegate {
        static let identifier = NSToolbarItem.Identifier("com.apple.SwiftUI.search")

        var text: Binding<String>?
        var submit: TriggerSubmitAction?
        let item = NSSearchToolbarItem(itemIdentifier: Coordinator.identifier)
        var toolbar: NSToolbar?

        override init() {
            super.init()
            item.searchField.delegate = self
        }

        func toolbarAllowedItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
            [.flexibleSpace, Coordinator.identifier]
        }

        func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
            [.flexibleSpace, Coordinator.identifier]
        }

        func toolbar(
            _ toolbar: NSToolbar,
            itemForItemIdentifier identifier: NSToolbarItem.Identifier,
            willBeInsertedIntoToolbar flag: Bool
        ) -> NSToolbarItem? {
            identifier == Coordinator.identifier ? item : nil
        }

        func controlTextDidChange(_ notification: Notification) {
            text?.wrappedValue = item.searchField.stringValue
        }

        func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
            if selector == #selector(NSResponder.insertNewline(_:)) {
                submit?(.search)
            }
            return false
        }

        func install(in window: NSWindow) {
            guard window.toolbar == nil else { return }
            let toolbar = NSToolbar(identifier: "com.apple.SwiftUI.searchToolbar")
            toolbar.delegate = self
            toolbar.displayMode = .iconOnly
            window.toolbar = toolbar
            self.toolbar = toolbar
        }

        func remove(from window: NSWindow?) {
            if let window, let toolbar, window.toolbar === toolbar {
                window.toolbar = nil
            }
            toolbar = nil
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> NSView { NSView() }

    func updateNSView(_ view: NSView, context: Context) {
        let coordinator = context.coordinator
        coordinator.text = text
        coordinator.submit = submit
        let field = coordinator.item.searchField
        if let prompt {
            field.placeholderString = prompt
        }
        let value = text.wrappedValue
        if field.stringValue != value {
            field.stringValue = value
        }
        // the view is not in its window yet at the first update
        DispatchQueue.main.async {
            if let window = view.window {
                coordinator.install(in: window)
            }
        }
    }

    static func dismantleNSView(_ view: NSView, coordinator: Coordinator) {
        coordinator.remove(from: view.window)
    }
}

#endif
