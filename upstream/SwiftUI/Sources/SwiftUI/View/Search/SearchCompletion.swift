//
//  SearchCompletion.swift
//  SwiftUI
//
//  Added for pearOS (BSD-2-Clause): suggestions given by a modifier of their own, and suggestions that complete the text.

public import SwiftUICore

private struct SearchSuggestionsViewKey: EnvironmentKey {
    static var defaultValue: AnyView? { nil }
}

private struct SearchCompleteKey: EnvironmentKey {
    static var defaultValue: ((String) -> Void)? { nil }
}

extension EnvironmentValues {
    var searchSuggestionsView: AnyView? {
        get { self[SearchSuggestionsViewKey.self] }
        set { self[SearchSuggestionsViewKey.self] = newValue }
    }

    var searchComplete: ((String) -> Void)? {
        get { self[SearchCompleteKey.self] }
        set { self[SearchCompleteKey.self] = newValue }
    }
}

private struct SearchCompletionModifier: ViewModifier {
    var completion: String
    @Environment(\.searchComplete) private var complete

    func body(content: Content) -> some View {
        if let complete {
            Button { complete(completion) } label: { content }
                .buttonStyle(.plain)
        } else {
            content
        }
    }
}

@available(SwiftUI_v4_0, *)
extension View {
    nonisolated public func searchSuggestions<S>(@ViewBuilder _ suggestions: () -> S) -> some View where S: View {
        environment(\.searchSuggestionsView, AnyView(suggestions()))
    }

    /// Choosing the view in a list of suggestions puts `completion` in the search field.
    nonisolated public func searchCompletion(_ completion: String) -> some View {
        modifier(SearchCompletionModifier(completion: completion))
    }
}
