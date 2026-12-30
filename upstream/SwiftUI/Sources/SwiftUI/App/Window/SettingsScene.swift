//
//  SettingsScene.swift
//  SwiftUI
//
//  Added for pearOS (BSD-2-Clause): the settings scene and window groups that present a value.

#if os(macOS)
import AppKit
#endif
public import Foundation
import OpenAttributeGraphShims
public import SwiftUICore

#if os(macOS)
// MARK: - Settings

/// A scene that presents the settings of the app, opened from the app menu.
@available(SwiftUI_v2_0, *)
@MainActor
@preconcurrency
public struct Settings<Content>: Scene where Content: View {
    var content: Content

    nonisolated public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some Scene {
        WindowSceneList(
            configuration: WindowSceneConfiguration(
                attributes: SettingsConfigurationAttributes(),
                mainContent: AnyView(content),
                title: nil,
                presentationDataType: nil,
                decoder: nil
            ),
            // The identifier of the window in Apple's SwiftUI.
            id: "com_apple_SwiftUI_Settings_window",
            contentType: Content.self
        )
        .commands {
            SettingsCommands()
        }
    }
}

@available(*, unavailable)
extension Settings: Sendable {}

struct SettingsConfigurationAttributes: WindowSceneConfigurationAttributes {
    func sceneListValue(_ configuration: WindowSceneConfiguration<Self>) -> SceneList.Item.Value {
        .settings(configuration.mainContent)
    }
}

private struct SettingsCommands: Commands {
    var body: some Commands {
        CommandGroup(replacing: .appSettings) {
            Button("Settings…") {
                (NSApp.delegate as? AppDelegate)?.openSettings()
            }
            .keyboardShortcut(",", modifiers: .command)
        }
    }
}
#endif

// MARK: - Window groups that present a value

/// The content of a window group that presents a value: the group's view with a binding to the window's value.
@available(SwiftUI_v4_0, *)
public struct PresentedWindowContent<Data, Content>: View where Data: Decodable, Data: Encodable, Data: Hashable, Content: View {
    var content: (Binding<Data?>) -> Content

    public var body: some View {
        PresentedWindowHost(content: content)
    }
}

@available(*, unavailable)
extension PresentedWindowContent: Sendable {}

private struct PresentedWindowHost<Data, Content>: View where Data: Hashable, Content: View {
    var content: (Binding<Data?>) -> Content

    @Environment(\.presentedWindowValue)
    private var initial

    @State
    private var changed: Data??

    var body: some View {
        content(Binding(
            get: { changed ?? (initial?.base as? Data) },
            set: { changed = .some($0) }
        ))
    }
}

private struct PresentedWindowValueKey: EnvironmentKey {
    static var defaultValue: AnyHashable? { nil }
}

extension EnvironmentValues {
    var presentedWindowValue: AnyHashable? {
        get { self[PresentedWindowValueKey.self] }
        set { self[PresentedWindowValueKey.self] = newValue }
    }
}

@available(SwiftUI_v4_0, *)
extension WindowGroup {
    nonisolated public init<D, C>(id: String, for type: D.Type, @ViewBuilder content: @escaping (Binding<D?>) -> C) where Content == PresentedWindowContent<D, C>, D: Decodable, D: Encodable, D: Hashable, C: View {
        self.init(presenting: type, id: id, title: nil, content: content)
    }

    @_disfavoredOverload
    nonisolated public init<D, C>(_ title: Text, id: String, for type: D.Type, @ViewBuilder content: @escaping (Binding<D?>) -> C) where Content == PresentedWindowContent<D, C>, D: Decodable, D: Encodable, D: Hashable, C: View {
        self.init(presenting: type, id: id, title: title, content: content)
    }

    nonisolated public init<D, C>(_ titleKey: LocalizedStringKey, id: String, for type: D.Type, @ViewBuilder content: @escaping (Binding<D?>) -> C) where Content == PresentedWindowContent<D, C>, D: Decodable, D: Encodable, D: Hashable, C: View {
        self.init(presenting: type, id: id, title: Text(titleKey), content: content)
    }

    @_disfavoredOverload
    nonisolated public init<S, D, C>(_ title: S, id: String, for type: D.Type, @ViewBuilder content: @escaping (Binding<D?>) -> C) where Content == PresentedWindowContent<D, C>, S: StringProtocol, D: Decodable, D: Encodable, D: Hashable, C: View {
        self.init(presenting: type, id: id, title: Text(title), content: content)
    }

    nonisolated public init<D, C>(for type: D.Type, @ViewBuilder content: @escaping (Binding<D?>) -> C) where Content == PresentedWindowContent<D, C>, D: Decodable, D: Encodable, D: Hashable, C: View {
        self.init(presenting: type, id: nil, title: nil, content: content)
    }

    @_disfavoredOverload
    nonisolated public init<D, C>(_ title: Text, for type: D.Type, @ViewBuilder content: @escaping (Binding<D?>) -> C) where Content == PresentedWindowContent<D, C>, D: Decodable, D: Encodable, D: Hashable, C: View {
        self.init(presenting: type, id: nil, title: title, content: content)
    }

    nonisolated public init<D, C>(_ titleKey: LocalizedStringKey, for type: D.Type, @ViewBuilder content: @escaping (Binding<D?>) -> C) where Content == PresentedWindowContent<D, C>, D: Decodable, D: Encodable, D: Hashable, C: View {
        self.init(presenting: type, id: nil, title: Text(titleKey), content: content)
    }

    @_disfavoredOverload
    nonisolated public init<S, D, C>(_ title: S, for type: D.Type, @ViewBuilder content: @escaping (Binding<D?>) -> C) where Content == PresentedWindowContent<D, C>, S: StringProtocol, D: Decodable, D: Encodable, D: Hashable, C: View {
        self.init(presenting: type, id: nil, title: Text(title), content: content)
    }
}

extension WindowGroup {
    nonisolated private init<D, C>(presenting: D.Type, id: String?, title: Text?, content: @escaping (Binding<D?>) -> C) where Content == PresentedWindowContent<D, C>, D: Decodable, D: Encodable, D: Hashable, C: View {
        self.init(id: id, title: title) { PresentedWindowContent(content: content) }
        presentationDataType = D.self
    }
}
