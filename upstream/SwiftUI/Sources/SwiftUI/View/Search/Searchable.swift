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

// MARK: - Suggestions

@available(SwiftUI_v3_0, *)
extension View {
    nonisolated public func searchable<S>(
        text: Binding<String>,
        placement: SearchFieldPlacement = .automatic,
        prompt: Text? = nil,
        @ViewBuilder suggestions: () -> S
    ) -> some View where S: View {
        modifier(SearchModifier(text: text, prompt: prompt, suggestions: AnyView(suggestions())))
    }

    nonisolated public func searchable<S>(
        text: Binding<String>,
        placement: SearchFieldPlacement = .automatic,
        prompt: LocalizedStringKey,
        @ViewBuilder suggestions: () -> S
    ) -> some View where S: View {
        modifier(SearchModifier(text: text, prompt: Text(prompt), suggestions: AnyView(suggestions())))
    }

    @_disfavoredOverload
    nonisolated public func searchable<V, S>(
        text: Binding<String>,
        placement: SearchFieldPlacement = .automatic,
        prompt: S,
        @ViewBuilder suggestions: () -> V
    ) -> some View where V: View, S: StringProtocol {
        modifier(SearchModifier(text: text, prompt: Text(prompt), suggestions: AnyView(suggestions())))
    }

    /// Shows or hides the suggestions at the given places.
    nonisolated public func searchSuggestions(
        _ visibility: Visibility,
        for placements: SearchSuggestionsPlacement.Set
    ) -> some View {
        transformEnvironment(\.hiddenSearchSuggestions) { hidden in
            if visibility == .hidden {
                hidden.formUnion(placements)
            } else if visibility == .visible {
                hidden.subtract(placements)
            }
        }
    }
}

// MARK: - searchFocused

@available(SwiftUI_v6_0, *)
extension View {
    nonisolated public func searchFocused(_ binding: FocusState<Bool>.Binding) -> some View {
        searchFocused(binding, equals: true)
    }

    nonisolated public func searchFocused<V>(
        _ binding: FocusState<V>.Binding,
        equals value: V
    ) -> some View where V: Hashable {
        environment(\.searchFocus, SearchFocusLink(isRequested: binding.wrappedValue == value) { focused in
            if focused {
                binding.wrappedValue = value
            } else if binding.wrappedValue == value {
                // no value is `false` for a Bool and `nil` for an optional
                if let none = false as? V {
                    binding.wrappedValue = none
                } else if let none = Optional<Any>.none as? V {
                    binding.wrappedValue = none
                }
            }
        })
    }
}

struct SearchFocusLink {
    var isRequested: Bool
    var changed: (Bool) -> Void
}

private struct SearchFocusLinkKey: EnvironmentKey {
    static var defaultValue: SearchFocusLink? { nil }
}

private struct HiddenSearchSuggestionsKey: EnvironmentKey {
    static var defaultValue: SearchSuggestionsPlacement.Set { [] }
}

extension EnvironmentValues {
    var searchFocus: SearchFocusLink? {
        get { self[SearchFocusLinkKey.self] }
        set { self[SearchFocusLinkKey.self] = newValue }
    }

    var hiddenSearchSuggestions: SearchSuggestionsPlacement.Set {
        get { self[HiddenSearchSuggestionsKey.self] }
        set { self[HiddenSearchSuggestionsKey.self] = newValue }
    }
}

// MARK: - SearchModifier

private struct SearchModifier: ViewModifier {
    @Binding var text: String
    var prompt: Text?
    var suggestions: AnyView?
    @Environment(\.triggerSubmission) private var submit
    @Environment(\.searchFocus) private var focus
    @Environment(\.hiddenSearchSuggestions) private var hiddenSuggestions

    func body(content: Content) -> some View {
        content.transformEnvironment(\.self) { environment in
            environment.setSearch(active: !text.isEmpty) { [binding = $text] in binding.wrappedValue = "" }
        }
        .background(
            PlatformItemListReader(flags: AllPlatformItemListFlags.self) { promptList in
                SearchHost(
                    text: $text,
                    prompt: promptList.items.first?.text?.string,
                    submit: submit,
                    focus: focus,
                    suggestions: hiddenSuggestions.contains(.menu) ? nil : suggestions
                )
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
    var focus: SearchFocusLink?
    var suggestions: AnyView?

    @MainActor
    final class Coordinator: NSObject, NSToolbarDelegate, NSSearchFieldDelegate {
        static let identifier = NSToolbarItem.Identifier("com.apple.SwiftUI.search")

        var text: Binding<String>?
        var submit: TriggerSubmitAction?
        let item = NSSearchToolbarItem(itemIdentifier: Coordinator.identifier)
        var toolbar: NSToolbar?
        var focus: SearchFocusLink?
        var suggestions: AnyView?
        var environment = EnvironmentValues()
        private var panel: NSPanel?
        private var isEditing = false

        /// The suggestions are a panel under the field, shown while the field is edited.
        func updateSuggestions() {
            let field = item.searchField
            guard isEditing, let suggestions, let parent = field.window else {
                closeSuggestions()
                return
            }
            let root = AnyView(
                VStack(alignment: .leading, spacing: 4) { suggestions }
                    .padding(8)
                    .frame(width: max(field.bounds.width, 200), alignment: .leading)
                    .environment(\.self, environment)
            )
            let host: NSHostingView<AnyView>
            if let panel, let old = panel.contentView as? NSHostingView<AnyView> {
                old.rootView = root
                host = old
            } else {
                host = NSHostingView(rootView: root)
                let panel = NSPanel(
                    contentRect: .zero,
                    styleMask: [.borderless, .nonactivatingPanel],
                    backing: .buffered,
                    defer: true
                )
                panel.hasShadow = true
                panel.backgroundColor = .windowBackgroundColor
                panel.contentView = host
                self.panel = panel
            }
            let size = host.fittingSize
            let below = parent.convertToScreen(field.convert(field.bounds, to: nil))
            panel?.setFrame(NSRect(x: below.minX, y: below.minY - size.height - 4, width: size.width, height: size.height), display: true)
            if let panel, panel.parent == nil, size.height > 8 {
                parent.addChildWindow(panel, ordered: .above)
            }
        }

        func closeSuggestions() {
            guard let panel else { return }
            panel.parent?.removeChildWindow(panel)
            panel.orderOut(nil)
        }

        func controlTextDidBeginEditing(_ notification: Notification) {
            began()
        }

        func searchFieldDidStartSearching(_ sender: NSSearchField) {
            began()
        }

        func began() {
            guard !isEditing else { return }
            isEditing = true
            focus?.changed(true)
            updateSuggestions()
        }

        func controlTextDidEndEditing(_ notification: Notification) {
            isEditing = false
            focus?.changed(false)
            closeSuggestions()
        }

        /// `searchFocused`: the field takes the keyboard when the program asks, and gives it up when it asks.
        func applyFocus() {
            guard let focus, let window = item.searchField.window else { return }
            let hasFocus = item.searchField.currentEditor() != nil
            if focus.isRequested, !hasFocus {
                window.makeFirstResponder(item.searchField)
                began()
            } else if !focus.isRequested, hasFocus {
                window.makeFirstResponder(nil)
            }
        }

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
            closeSuggestions()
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
        coordinator.focus = focus
        coordinator.suggestions = suggestions
        coordinator.environment = context.environment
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
                coordinator.applyFocus()
                coordinator.updateSuggestions()
            }
        }
    }

    static func dismantleNSView(_ view: NSView, coordinator: Coordinator) {
        coordinator.remove(from: view.window)
    }
}

#endif
