//
//  MenuPickerStyle.swift
//  SwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 3B107758489FA4A296571EA067C9AECB (SwiftUI)

import OpenAttributeGraphShims
@_spi(ForSwiftUIOnly)
public import SwiftUICore

#if os(macOS)
import AppKit
#endif

// MARK: - PickerStyle + Menu

@available(SwiftUI_v2_0, *)
@available(SwiftUI_tvOS_v5_0, *)
@available(watchOS, unavailable)
extension PickerStyle where Self == MenuPickerStyle {
    /// A picker style that presents the options as a menu when the user presses a
    /// button, or as a submenu when nested within a larger menu.
    ///
    /// Use this style when there are more than five options. Consider using
    /// ``PickerStyle/inline`` when there are fewer than five options.
    ///
    /// The button itself indicates the selected option. You can include additional
    /// controls in the set of options, such as a button to customize the list of
    /// options.
    ///
    /// To apply this style to a picker, or to a view that contains pickers, use the
    /// ``View/pickerStyle(_:)`` modifier.
    @_alwaysEmitIntoClient
    public static var menu: MenuPickerStyle { .init() }
}

// MARK: - MenuPickerStyle

/// A picker style that presents the options as a menu when the user presses a
/// button, or as a submenu when nested within a larger menu.
///
/// You can also use ``PickerStyle/menu`` to construct this style.
@available(SwiftUI_v2_0, *)
@available(SwiftUI_tvOS_v5_0, *)
@available(watchOS, unavailable)
public struct MenuPickerStyle: PickerStyle {
    /// Creates a menu picker style.
    public init() {
        _swiftUIEmptyStub()
    }

    public static func _makeView<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewInputs
    ) -> _ViewOutputs where SelectionValue: Hashable {
        let configuration = value.value[offset: { .of(&$0.configuration) }]
        let body = _GraphValue(Body(configuration: configuration, isBordered: true))
        return Body<SelectionValue>.Value._makeView(view: body, inputs: inputs)
    }

    public static func _makeViewList<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewListInputs
    ) -> _ViewListOutputs where SelectionValue: Hashable {
        let configuration = value.value[offset: { .of(&$0.configuration) }]
        let body = _GraphValue(Body(configuration: configuration, isBordered: true))
        return Body<SelectionValue>.Value._makeViewList(view: body, inputs: inputs)
    }
}

@available(*, unavailable)
extension MenuPickerStyle: Sendable {}

// MARK: - BorderlessMenuPickerStyle

#if os(macOS)
@_spi(Private)
@available(SwiftUI_v3_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
public struct BorderlessMenuPickerStyle: PickerStyle {
    public init() {
        _swiftUIEmptyStub()
    }

    public static func _makeView<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewInputs
    ) -> _ViewOutputs where SelectionValue: Hashable {
        let configuration = value.value[offset: { .of(&$0.configuration) }]
        let body = _GraphValue(MenuPickerStyle.Body(configuration: configuration, isBordered: false))
        return MenuPickerStyle.Body<SelectionValue>.Value._makeView(view: body, inputs: inputs)
    }

    public static func _makeViewList<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewListInputs
    ) -> _ViewListOutputs where SelectionValue: Hashable {
        let configuration = value.value[offset: { .of(&$0.configuration) }]
        let body = _GraphValue(MenuPickerStyle.Body(configuration: configuration, isBordered: false))
        return MenuPickerStyle.Body<SelectionValue>.Value._makeViewList(view: body, inputs: inputs)
    }
}

@_spi(Private)
@available(*, unavailable)
extension BorderlessMenuPickerStyle: Sendable {}
#endif

// MARK: - MenuPickerStyle.Body

extension MenuPickerStyle {
    // Construct subview groups in this module to avoid a generic copy failure with static linking in Swift 6.3.3.
    struct Body<SelectionValue>: Rule where SelectionValue: Hashable {
        @Attribute var configuration: PickerStyleConfiguration<SelectionValue>
        var isBordered: Bool

        var value: some View {
            StaticIf(in: .menu) {
                menu
            } else: {
                #if os(macOS)
                StaticIf(ButtonStylePredicate<AccessoryBarButtonStyle>.self) {
                    popUpButton(style: .accessoryBar)
                        .modifier(LabelsHiddenModifier().requiring(buttonStyle: .accessoryBar))
                } else: {
                    StaticIf(ButtonStylePredicate<AccessoryBarActionButtonStyle>.self) {
                        popUpButton(style: .accessoryBarAction)
                            .modifier(LabelsHiddenModifier().requiring(buttonStyle: .accessoryBarAction))
                    } else: {
                        StaticIf(StyleContextAcceptsPredicate<ToolbarStyleContext>.self) {
                            popUpButton(style: .textured)
                                .modifier(LabelsHiddenModifier().requiring(buttonStyle: .accessoryBar))
                                .platformItemChildren(
                                    systemItem: .menu,
                                    primaryAction: nil,
                                    menuIndicatorVisibility: .automatic,
                                    controlSize: .regular
                                ) {
                                    Group {
                                        GroupElementsOfContent(subviews: content) { children in
                                            PickerContentView(selection: configuration.multiSelection, items: children)
                                        }
                                    }
                                }
                        } else: {
                            popUpButton(style: .normal)
                        }
                    }
                }
                #else
                popUpButton
                #endif
            }
        }

        private var menu: some View {
            Group {
                GroupElementsOfContent(subviews: content) { children in
                    Menu {
                        PickerContentView(selection: configuration.multiSelection, items: children)
                    } label: {
                        configuration.label
                    }
                    .menuStyle(DefaultMenuStyle())
                }
            }
        }

        #if os(macOS)
        private func popUpButton(style: AppKitMenuConfiguration.Style) -> some View {
            _UnaryViewAdaptor {
                Group {
                    GroupElementsOfContent(subviews: content) { children in
                        PopUpButton(
                            children: children,
                            configuration: configuration,
                            menuButtonStyle: isBordered ? style : .borderless
                        )
                    }
                }
            }
        }
        #else
        private var popUpButton: some View {
            Group {
                GroupElementsOfContent(subviews: content) { children in
                    PopUpButton(children: children, configuration: configuration)
                }
            }
        }
        #endif

        private var content: some View {
            configuration.content
                .sectionStyle(MenuPickerOptionSectionStyle())
                .styleContext(.menu)
        }
    }
}

// MARK: - MenuPickerOptionSectionStyle

struct MenuPickerOptionSectionStyle: SectionStyle {
    func makeBody(configuration: Configuration) -> some View {
        #if os(macOS)
        Divider()._untagged()
        #endif
        configuration.header
            .platformItemSystemType(.section)
            ._untagged()
        configuration.content
        Divider()._untagged()
    }
}

// FIXME: - Temporary pop-up button control

struct PopUpButton<SelectionValue>: View where SelectionValue: Hashable {
    var children: SubviewsCollection
    var configuration: PickerStyleConfiguration<SelectionValue>
    #if os(macOS)
    var menuButtonStyle: AppKitMenuConfiguration.Style
    #endif

    #if os(macOS)
    // The titles of the options come from their platform items, as for the segmented control.
    var body: some View {
        LabeledContent {
            PlatformItemListReader(flags: AllPlatformItemListFlags.self) { list in
                AppKitPopUpButton(
                    titles: list.items.map { $0.text?.string ?? "" },
                    selectedIndex: selectedIndex,
                    isBordered: menuButtonStyle != .borderless,
                    select: select
                )
                .fixedSize()
            } source: {
                ForEach(children) { $0 }
                    .forcePlatformItem()
            }
        } label: {
            configuration.label
        }
    }

    private var selectedIndex: Int? {
        guard let selection = configuration.multiSelection.first?.wrappedValue else { return nil }
        return children.firstIndex { $0.base.traits.tag(for: SelectionValue.self) == selection }
            .map { children.distance(from: children.startIndex, to: $0) }
    }

    private func select(_ offset: Int) {
        let index = children.index(children.startIndex, offsetBy: offset)
        guard let tag = children[index].base.traits.tag(for: SelectionValue.self) else { return }
        for selection in configuration.multiSelection {
            selection.wrappedValue = tag
        }
    }
    #else
    var body: some View { EmptyView() }
    #endif
}

#if os(macOS)
private struct AppKitPopUpButton: NSViewRepresentable {
    var titles: [String]
    var selectedIndex: Int?
    var isBordered: Bool
    var select: (Int) -> Void

    final class Coordinator: NSObject {
        var select: ((Int) -> Void)?

        @MainActor
        @objc func changed(_ sender: NSPopUpButton) {
            select?(sender.indexOfSelectedItem)
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> NSPopUpButton {
        let button = NSPopUpButton(frame: .zero, pullsDown: false)
        button.target = context.coordinator
        button.action = #selector(Coordinator.changed(_:))
        return button
    }

    func updateNSView(_ button: NSPopUpButton, context: Context) {
        context.coordinator.select = select
        if button.itemTitles != titles {
            button.removeAllItems()
            // NSMenu, not addItem(withTitle:): equal titles stay separate items.
            for title in titles {
                button.menu?.addItem(NSMenuItem(title: title, action: nil, keyEquivalent: ""))
            }
        }
        button.selectItem(at: selectedIndex ?? -1)
        button.isBordered = isBordered
        button.isEnabled = context.environment.isEnabled
    }
}
#endif
