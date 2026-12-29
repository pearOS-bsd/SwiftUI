//
//  ContentUnavailableView.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).  The placeholder for a view without content.

#if os(macOS)

@_spi(ForSwiftUIOnly)
public import SwiftUICore

@available(SwiftUI_v5_0, *)
public struct ContentUnavailableView<Label, Description, Actions>: View
    where Label: View, Description: View, Actions: View {
    private var label: Label
    private var description: Description
    private var actions: Actions

    public init(
        @ViewBuilder label: () -> Label,
        @ViewBuilder description: () -> Description = { EmptyView() },
        @ViewBuilder actions: () -> Actions = { EmptyView() }
    ) {
        self.label = label()
        self.description = description()
        self.actions = actions()
    }

    @MainActor
    public var body: some View {
        VStack(spacing: 6) {
            label
                .labelStyle(UnavailableLabelStyle())
            description
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            actions
                .padding(.top, 8)
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

@available(*, unavailable)
extension ContentUnavailableView: Sendable {}

private struct UnavailableLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        VStack(spacing: 10) {
            configuration.icon
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
            configuration.title
                .font(.title2.bold())
                .multilineTextAlignment(.center)
        }
    }
}

@available(SwiftUI_v5_0, *)
extension ContentUnavailableView
    where Label == SwiftUI.Label<Text, Image>, Description == Text?, Actions == EmptyView {
    nonisolated public init(_ title: LocalizedStringKey, image name: String, description: Text? = nil) {
        self.init {
            SwiftUI.Label { Text(title) } icon: { Image(name) }
        } description: {
            description
        }
    }

    nonisolated public init(_ title: LocalizedStringKey, systemImage name: String, description: Text? = nil) {
        self.init {
            SwiftUI.Label { Text(title) } icon: { Image(systemName: name) }
        } description: {
            description
        }
    }

    @_disfavoredOverload
    nonisolated public init<S>(_ title: S, image name: String, description: Text? = nil) where S: StringProtocol {
        self.init {
            SwiftUI.Label { Text(title) } icon: { Image(name) }
        } description: {
            description
        }
    }

    @_disfavoredOverload
    nonisolated public init<S>(_ title: S, systemImage name: String, description: Text? = nil) where S: StringProtocol {
        self.init {
            SwiftUI.Label { Text(title) } icon: { Image(systemName: name) }
        } description: {
            description
        }
    }
}

// MARK: - Search

@available(SwiftUI_v5_0, *)
public struct SearchUnavailableContent {
    public struct Label: View {
        var text: String?

        @MainActor
        public var body: some View {
            SwiftUI.Label {
                if let text {
                    Text("No Results for “\(text)”")
                } else {
                    Text("No Results")
                }
            } icon: {
                Image(systemName: "magnifyingglass")
            }
        }
    }

    public struct Description: View {
        @MainActor
        public var body: some View {
            Text("Check the spelling or try a new search.")
        }
    }

    public struct Actions: View {
        @MainActor
        public var body: some View {
            EmptyView()
        }
    }
}

@available(*, unavailable)
extension SearchUnavailableContent: Sendable {}

@available(*, unavailable)
extension SearchUnavailableContent.Label: Sendable {}

@available(*, unavailable)
extension SearchUnavailableContent.Description: Sendable {}

@available(*, unavailable)
extension SearchUnavailableContent.Actions: Sendable {}

@available(SwiftUI_v5_0, *)
extension ContentUnavailableView
    where Label == SearchUnavailableContent.Label, Description == SearchUnavailableContent.Description,
    Actions == SearchUnavailableContent.Actions {
    public static var search: ContentUnavailableView<Label, Description, Actions> {
        ContentUnavailableView {
            SearchUnavailableContent.Label()
        } description: {
            SearchUnavailableContent.Description()
        } actions: {
            SearchUnavailableContent.Actions()
        }
    }

    public static func search(text: String) -> ContentUnavailableView<Label, Description, Actions> {
        ContentUnavailableView {
            SearchUnavailableContent.Label(text: text)
        } description: {
            SearchUnavailableContent.Description()
        } actions: {
            SearchUnavailableContent.Actions()
        }
    }
}

#endif
