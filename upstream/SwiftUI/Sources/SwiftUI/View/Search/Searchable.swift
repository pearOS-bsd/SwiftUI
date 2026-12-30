//
//  Searchable.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).  `View.searchable` for macOS: as Apple's, a search field item in the window's
//  toolbar.  Compared with Apple's in tests/search.  A toolbar that the program made itself is left alone.

#if os(macOS)

import AppKit
import UIFoundation_Private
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

// MARK: - isPresented

@available(SwiftUI_v5_0, *)
extension View {
    /// `isPresented` is true while the search field has the keyboard or holds a text.
    nonisolated public func searchable(
        text: Binding<String>,
        isPresented: Binding<Bool>,
        placement: SearchFieldPlacement = .automatic,
        prompt: Text? = nil
    ) -> some View {
        modifier(SearchModifier(text: text, prompt: prompt, isPresented: isPresented))
    }

    nonisolated public func searchable(
        text: Binding<String>,
        isPresented: Binding<Bool>,
        placement: SearchFieldPlacement = .automatic,
        prompt: LocalizedStringKey
    ) -> some View {
        modifier(SearchModifier(text: text, prompt: Text(prompt), isPresented: isPresented))
    }

    @_disfavoredOverload
    nonisolated public func searchable<S>(
        text: Binding<String>,
        isPresented: Binding<Bool>,
        placement: SearchFieldPlacement = .automatic,
        prompt: S
    ) -> some View where S: StringProtocol {
        modifier(SearchModifier(text: text, prompt: Text(prompt), isPresented: isPresented))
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
        modifier(SearchFocusModifier(binding: binding, value: value))
    }
}

/// The search field is one of the places the program's `FocusState` can name: an entry of the focus store whose state
/// this modifier keeps.  Setting the value asks the field to take the keyboard; a focused field gives the value.
private struct SearchFocusModifier<Value: Hashable>: ViewModifier {
    var binding: FocusState<Value>.Binding
    var value: Value
    @State private var field = SearchFieldState(
        searchState: .notSearching, suggestionPlacement: .menu, text: AttributedString(), isFocused: false,
        focusUpdate: .empty
    )

    func body(content: Content) -> some View {
        content
            .environment(\.searchFocus, SearchFocusLink(update: field.focusUpdate) { focused in
                field.isFocused = focused
                if focused {
                    binding.wrappedValue = value
                } else {
                    field.searchState = .notSearching
                }
            })
            .transformPreference(FocusStoreList.Key.self) { [field = $field, binding, value] list in
                list.append(.init(
                    version: .init(forUpdate: ()),
                    propertyID: binding.propertyID,
                    bindingUpdateAction: FocusStateBindingUpdateAction(binding: binding, value: value),
                    storeUpdateAction: FocusStoreUpdateAction(value: value, focusScopes: [], searchFieldState: field),
                    responder: nil,
                    bridge: nil,
                    isFocused: field.wrappedValue.isFocused
                ))
            }
    }
}

struct SearchFocusLink {
    /// The last time the program asked for the field to take or to give up the keyboard.
    var update: SearchFocusUpdate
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
    var isPresented: Binding<Bool>?
    var tokens: SearchTokens?
    @Environment(\.triggerSubmission) private var submit
    @Environment(\.searchFocus) private var focus
    @Environment(\.hiddenSearchSuggestions) private var hiddenSuggestions
    @Environment(\.searchSuggestionsView) private var modifierSuggestions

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
                    isPresented: isPresented,
                    suggestions: hiddenSuggestions.contains(.menu) ? nil : suggestions ?? modifierSuggestions,
                    tokens: tokens
                )
            } source: {
                prompt
            }
        )
    }
}

// MARK: - Tokens

struct SearchTokens {
    var items: [(id: AnyHashable, view: AnyView)]
    /// Removes the tokens whose ids are not listed.
    var keep: ([AnyHashable]) -> Void
}

private final class TokenAttachment: NSTextAttachment {
    var id: AnyHashable = 0

    convenience init(id: AnyHashable) {
        self.init(data: nil, ofType: nil)
        self.id = id
    }
}

@available(SwiftUI_v5_0, *)
extension View {
    /// The tokens are attachments in the search field, before the text; deleting one removes it from the program's.
    nonisolated public func searchable<C>(
        text: Binding<String>,
        editableTokens: Binding<C>,
        isPresented: Binding<Bool>,
        placement: SearchFieldPlacement = .automatic,
        prompt: Text? = nil,
        @ViewBuilder token: @escaping (Binding<C.Element>) -> some View
    ) -> some View where C: RandomAccessCollection, C: RangeReplaceableCollection, C.Element: Identifiable {
        let items = editableTokens.wrappedValue.map { element in
            let binding = Binding<C.Element>(get: {
                editableTokens.wrappedValue.first { $0.id == element.id } ?? element
            }, set: { new in
                var all = editableTokens.wrappedValue
                if let index = all.firstIndex(where: { $0.id == element.id }) {
                    all.replaceSubrange(index ..< all.index(after: index), with: [new])
                    editableTokens.wrappedValue = all
                }
            })
            return (id: AnyHashable(element.id), view: AnyView(token(binding)))
        }
        return modifier(SearchModifier(
            text: text, prompt: prompt, isPresented: isPresented,
            tokens: SearchTokens(items: items) { kept in
                editableTokens.wrappedValue.removeAll { !kept.contains(AnyHashable($0.id)) }
            }
        ))
    }
}

// MARK: - SearchHost

private struct SearchHost: NSViewRepresentable {
    var text: Binding<String>
    var prompt: String?
    var submit: TriggerSubmitAction?
    var focus: SearchFocusLink?
    var isPresented: Binding<Bool>?
    var suggestions: AnyView?
    var tokens: SearchTokens?

    @MainActor
    final class Coordinator: NSObject, NSToolbarDelegate, NSSearchFieldDelegate {
        static let identifier = NSToolbarItem.Identifier("com.apple.SwiftUI.search")

        var text: Binding<String>?
        var submit: TriggerSubmitAction?
        let item = NSSearchToolbarItem(itemIdentifier: Coordinator.identifier)
        var toolbar: NSToolbar?
        var focus: SearchFocusLink?
        var isPresented: Binding<Bool>?
        private var appliedPresented = false
        var suggestions: AnyView?
        var tokens: SearchTokens?
        var environment = EnvironmentValues()
        private var panel: NSPanel?
        private var isEditing = false
        private var responderObservation: NSKeyValueObservation?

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
                    .environment(\.searchComplete) { [weak self] completion in
                        self?.item.searchField.stringValue = completion
                        self?.text?.wrappedValue = completion
                        self?.submit?(.search)
                        self?.closeSuggestions()
                    }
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
            appliedPresented = true
            isPresented?.wrappedValue = true
            updateSuggestions()
        }

        func controlTextDidEndEditing(_ notification: Notification) {
            ended()
        }

        func ended() {
            guard isEditing else { return }
            isEditing = false
            focus?.changed(false)
            if item.searchField.stringValue.isEmpty {
                appliedPresented = false
                isPresented?.wrappedValue = false
            }
            closeSuggestions()
        }

        private var appliedFocus = SearchFocusUpdate.empty

        /// `searchFocused`: the field takes the keyboard when the program asks, and gives it up when it asks.
        func applyFocus() {
            guard let focus, let window = item.searchField.window, focus.update != appliedFocus else { return }
            appliedFocus = focus.update
            let hasFocus = item.searchField.currentEditor() != nil
            if focus.update.value, !hasFocus {
                window.makeFirstResponder(item.searchField)
                began()
            } else if !focus.update.value, hasFocus {
                window.makeFirstResponder(nil)
            }
        }

        /// The program presents or dismisses the search.
        func applyPresented() {
            guard let value = isPresented?.wrappedValue, let window = item.searchField.window,
                  value != appliedPresented else { return }
            appliedPresented = value
            if value {
                window.makeFirstResponder(item.searchField)
                began()
            } else {
                item.searchField.stringValue = ""
                text?.wrappedValue = ""
                if item.searchField.currentEditor() != nil {
                    window.makeFirstResponder(nil)
                }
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
            guard let tokens else {
                text?.wrappedValue = item.searchField.stringValue
                return
            }
            let (kept, typed) = contents()
            if kept.count < tokens.items.count {
                tokens.keep(kept)
            }
            text?.wrappedValue = typed
        }

        /// The tokens and the text that the field holds.
        private func contents() -> ([AnyHashable], String) {
            let string = item.searchField.attributedStringValue
            var ids: [AnyHashable] = []
            string.enumerateAttribute(.attachment, in: NSRange(location: 0, length: string.length)) { value, _, _ in
                if let token = value as? TokenAttachment {
                    ids.append(token.id)
                }
            }
            return (ids, string.string.replacingOccurrences(of: "\u{fffc}", with: ""))
        }

        /// The field shows the program's tokens as attachments before its text.
        func showTokens() {
            guard let tokens, let text else { return }
            let field = item.searchField
            let ids = tokens.items.map(\.id)
            guard contents() != (ids, text.wrappedValue) else { return }
            field.allowsEditingTextAttributes = true
            let font = field.font ?? NSFont.systemFont(ofSize: NSFont.systemFontSize)
            let string = NSMutableAttributedString()
            for token in tokens.items {
                let attachment = TokenAttachment(id: token.id)
                let renderer = ImageRenderer(content: token.view
                    .font(.system(size: font.pointSize - 1))
                    .padding(.horizontal, 5)
                    .background(RoundedRectangle(cornerRadius: 4).fill(Color.accentColor.opacity(0.25)))
                    .environment(\.self, environment))
                renderer.scale = field.window?.backingScaleFactor ?? 2
                if let image = renderer.nsImage {
                    attachment.image = image
                    attachment.bounds = CGRect(x: 0, y: font.descender, width: image.size.width, height: image.size.height)
                }
                string.append(NSAttributedString(attachment: attachment))
            }
            string.append(NSAttributedString(string: text.wrappedValue))
            string.addAttributes([.font: font, .foregroundColor: NSColor.controlTextColor],
                                 range: NSRange(location: 0, length: string.length))
            field.attributedStringValue = string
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
            // a field that loses the keyboard before anything was typed ends no editing: watch the window
            responderObservation = window.observe(\.firstResponder) { [weak self] window, _ in
                // on the next turn: the field hands the keyboard to its editor through the window
                DispatchQueue.main.async {
                    MainActor.assumeIsolated { self?.responderChanged(in: window) }
                }
            }
        }

        private func responderChanged(in window: NSWindow) {
            let field = item.searchField
            let responder = window.firstResponder
            if responder === field || (responder as? NSText)?.delegate === field {
                began()
            } else {
                ended()
            }
        }

        func remove(from window: NSWindow?) {
            closeSuggestions()
            responderObservation = nil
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
        coordinator.isPresented = isPresented
        coordinator.suggestions = suggestions
        coordinator.tokens = tokens
        coordinator.environment = context.environment
        let field = coordinator.item.searchField
        if let prompt {
            field.placeholderString = prompt
        }
        let value = text.wrappedValue
        if tokens != nil {
            coordinator.showTokens()
        } else if field.stringValue != value {
            field.stringValue = value
        }
        // the view is not in its window yet at the first update
        DispatchQueue.main.async {
            if let window = view.window {
                coordinator.install(in: window)
                coordinator.applyFocus()
                coordinator.applyPresented()
                coordinator.updateSuggestions()
            }
        }
    }

    static func dismantleNSView(_ view: NSView, coordinator: Coordinator) {
        coordinator.remove(from: view.window)
    }
}

#endif
