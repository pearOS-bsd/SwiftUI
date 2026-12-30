//
//  WindowScenes.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).  The `Window` scene, window resizability, scene visibility and the actions that
//  open a scene's window or give the current one.  Declarations are Apple's (the public interface; `defaultVisibility`
//  on a scene and `withCurrentWindow` are private API that System Settings imports).  Compared with Apple's in
//  tests/settings.

#if os(macOS)
import AppKit
#endif
public import Foundation
import OpenAttributeGraphShims
@_spi(ForSwiftUIOnly)
public import SwiftUICore

// MARK: - Window

/// A scene that presents its content in a single, unique window.
@available(SwiftUI_v4_0, *)
public struct Window<Content>: Scene where Content: View {
    var title: Text
    var id: String
    var content: Content

    public init(_ title: Text, id: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.id = id
        self.content = content()
    }

    public init(_ titleKey: LocalizedStringKey, id: String, @ViewBuilder content: () -> Content) {
        self.init(Text(titleKey), id: id, content: content)
    }

    @_disfavoredOverload
    public init<S>(_ title: S, id: String, @ViewBuilder content: () -> Content) where S: StringProtocol {
        self.init(Text(title), id: id, content: content)
    }

    public var body: some Scene {
        WindowSceneList(
            configuration: WindowSceneConfiguration(
                attributes: SingleWindowConfigurationAttributes(),
                mainContent: AnyView(content),
                title: title,
                presentationDataType: nil,
                decoder: nil
            ),
            id: id,
            contentType: Content.self
        )
    }
}

@available(*, unavailable)
extension Window: Sendable {}

struct SingleWindowConfigurationAttributes: WindowSceneConfigurationAttributes {
    func sceneListValue(_ configuration: WindowSceneConfiguration<Self>) -> SceneList.Item.Value {
        .singleWindow(configuration)
    }
}

typealias SingleWindowConfiguration = WindowSceneConfiguration<SingleWindowConfigurationAttributes>

// MARK: - WindowResizability

/// How the size of a window follows its content.
@available(SwiftUI_v5_0, *)
public struct WindowResizability: Sendable {
    enum Role: Sendable {
        case automatic, contentSize, contentMinSize
    }

    var role: Role

    public static var automatic: WindowResizability = .init(role: .automatic)
    public static var contentSize: WindowResizability = .init(role: .contentSize)
    public static var contentMinSize: WindowResizability = .init(role: .contentMinSize)
}

#if os(macOS)

// MARK: - Scene modifiers

@available(SwiftUI_v5_0, *)
extension Scene {
    nonisolated public func windowResizability(_ resizability: WindowResizability) -> some Scene {
        modifier(SceneItemModifier(change: SceneItemChange(resizability: resizability.role)))
    }

    /// `.hidden`: the scene's window is not opened when the application starts.
    nonisolated public func defaultVisibility(_ visibility: Visibility) -> some Scene {
        modifier(SceneItemModifier(change: SceneItemChange(defaultVisibility: visibility)))
    }
}

struct SceneItemChange: Equatable {
    var resizability: WindowResizability.Role?
    var defaultVisibility: Visibility?
    #if os(macOS)
    var toolbarStyle: NSWindow.ToolbarStyle?
    var showsTitle: Bool?
    var hidesTitleBar: Bool?
    var level: WindowLevel.Role?
    var dragsByBackground: Bool?
    var removesCommands: Bool?
    var restorable: Bool?
    var accessibilityIdentifier: String?
    var placement: WindowPlacementProvider?
    var shouldClose: WindowCloseProvider?
    #endif

    /// Adds the values of `other`.
    mutating func merge(_ other: SceneItemChange) {
        resizability = other.resizability ?? resizability
        defaultVisibility = other.defaultVisibility ?? defaultVisibility
        #if os(macOS)
        toolbarStyle = other.toolbarStyle ?? toolbarStyle
        showsTitle = other.showsTitle ?? showsTitle
        hidesTitleBar = other.hidesTitleBar ?? hidesTitleBar
        level = other.level ?? level
        dragsByBackground = other.dragsByBackground ?? dragsByBackground
        removesCommands = other.removesCommands ?? removesCommands
        restorable = other.restorable ?? restorable
        accessibilityIdentifier = other.accessibilityIdentifier ?? accessibilityIdentifier
        placement = other.placement ?? placement
        shouldClose = other.shouldClose ?? shouldClose
        #endif
    }
}

struct SceneItemModifier: PrimitiveSceneModifier {
    var change: SceneItemChange

    static func _makeScene(
        modifier: _GraphValue<Self>,
        inputs: _SceneInputs,
        body: @escaping (_Graph, _SceneInputs) -> _SceneOutputs
    ) -> _SceneOutputs {
        var outputs = body(_Graph(), inputs)
        if let list = outputs.preferences.sceneList {
            outputs.preferences.sceneList = Attribute(
                ApplySceneItemChange(change: modifier[offset: { .of(&$0.change) }].value, list: list)
            )
        }
        return outputs
    }
}

private struct ApplySceneItemChange: Rule {
    @Attribute var change: SceneItemChange
    @Attribute var list: SceneList

    var value: SceneList {
        var result = list
        for index in result.items.indices {
            if let resizability = change.resizability {
                result.items[index].resizability = resizability
            }
            if let visibility = change.defaultVisibility {
                result.items[index].defaultVisibility = visibility
            }
            result.items[index].change.merge(change)
            if change.removesCommands == true {
                result.items[index].options.insert(.commandsRemoved)
            }
        }
        return result
    }
}

// MARK: - OpenWindowAction

/// An action that opens the window of the scene with an identifier.
@available(SwiftUI_v4_0, *)
@MainActor
@preconcurrency
public struct OpenWindowAction {
    /// Opens the window that presents values of the given type, or brings the one already presenting `value` forward.
    public func callAsFunction<D>(value: D) where D: Decodable, D: Encodable, D: Hashable {
        open(id: nil, value: AnyHashable(value), type: D.self)
    }

    public func callAsFunction<D>(id: String, value: D) where D: Decodable, D: Encodable, D: Hashable {
        open(id: id, value: AnyHashable(value), type: D.self)
    }

    private func open(id: String?, value: AnyHashable, type: Any.Type) {
        guard let delegate = NSApplication.shared.delegate as? AppDelegate,
              delegate.openWindow(id: id, value: value, type: type) else {
            Log.runtimeIssues("openWindow: no scene presents the value %@", ["\(type)" as NSString])
            return
        }
    }

    public func callAsFunction(id: String) {
        guard let delegate = NSApplication.shared.delegate as? AppDelegate, delegate.openWindow(id: id) else {
            Log.runtimeIssues("openWindow: no scene has the identifier %@", [id as NSString])
            return
        }
    }
}

@available(SwiftUI_v4_0, *)
extension OpenWindowAction: Sendable {}

@available(SwiftUI_v4_0, *)
extension EnvironmentValues {
    public var openWindow: OpenWindowAction {
        MainActor.assumeIsolated { OpenWindowAction() }
    }
}

// MARK: - WithCurrentWindowAction

/// Calls a closure with the window that shows the view.
public struct WithCurrentWindowAction {
    var host: CurrentWindowHost?

    public func callAsFunction(_ body: (NSWindow?) -> Void) {
        MainActor.assumeIsolated {
            body(host?.view?.window)
        }
    }
}

/// The hosting view of an environment.  One object per hosting view, so that the environment does not change at every
/// update.
final class CurrentWindowHost {
    weak var view: NSView?

    init(_ view: NSView) {
        self.view = view
    }
}

private struct CurrentWindowHostKey: EnvironmentKey {
    static var defaultValue: CurrentWindowHost? { nil }
}

extension EnvironmentValues {
    var currentWindowHost: CurrentWindowHost? {
        get { self[CurrentWindowHostKey.self] }
        set { self[CurrentWindowHostKey.self] = newValue }
    }

    public var withCurrentWindow: WithCurrentWindowAction {
        WithCurrentWindowAction(host: currentWindowHost)
    }
}

#endif
