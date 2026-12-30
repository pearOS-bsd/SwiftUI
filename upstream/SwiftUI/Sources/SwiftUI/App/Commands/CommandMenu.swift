//
//  CommandMenu.swift
//  SwiftUI
//
//  Added for pearOS (BSD-2-Clause): a menu of the app's own in the menu bar.

import OpenAttributeGraphShims
import Foundation
public import SwiftUICore

/// Command menus are stand-alone, top-level containers for controls that perform related, app-specific commands.
@available(SwiftUI_v2_0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
public struct CommandMenu<Content>: Commands where Content: View {
    var name: Text
    var content: Content

    public init(_ nameKey: LocalizedStringKey, @ViewBuilder content: () -> Content) {
        self.init(Text(nameKey), content: content)
    }

    public init(_ name: Text, @ViewBuilder content: () -> Content) {
        self.name = name
        self.content = content()
    }

    @_disfavoredOverload
    public init<S>(_ name: S, @ViewBuilder content: () -> Content) where S: StringProtocol {
        self.init(Text(name), content: content)
    }

    nonisolated public static func _makeCommands(
        content: _GraphValue<Self>,
        inputs: _CommandsInputs
    ) -> _CommandsOutputs {
        var outputs = PreferencesOutputs()
        outputs.makePreferenceWriter(
            inputs: inputs.preferences,
            key: CommandsList.Key.self,
            value: Attribute(MakeList(menu: content.value, id: UUID()))
        )
        return .init(preferences: outputs)
    }

    private struct MakeList: Rule {
        @Attribute var menu: CommandMenu
        // One identifier for the life of the menu, so that the menu bar keeps its item.
        let id: UUID

        var value: CommandsList {
            CommandsList(items: [
                .init(value: .operation(menu.operation(id: id)), version: DisplayList.Version(forUpdate: ())),
            ])
        }
    }

    private func operation(id: UUID) -> CommandOperation {
        CommandOperation(mutation: .topLevel, placement: CommandGroupPlacement(name: name, id: id), content: content)
    }

    public var body: some Commands {
        EmptyCommands()
    }

    public func _resolve(into resolved: inout _ResolvedCommands) {
        let operation = operation(id: UUID())
        operation.resolver?(operation, &resolved)
    }
}

@available(*, unavailable)
extension CommandMenu: Sendable {}
