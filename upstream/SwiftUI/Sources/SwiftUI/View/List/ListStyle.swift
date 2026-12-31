//
//  ListStyle.swift
//  SwiftUI
//
//  Audited for 6.5.4
//  Status: WIP

import SwiftUICore

protocol ListStyleContext: StyleContext {}

extension ListStyleContext {
    static func accepts<Q>(_ query: Q.Type, at: Int) -> Bool {
        query == AnyListStyleContext.self || query == Self.self
    }
}

struct AnyListStyleContext: ListStyleContext {
    static func accepts<Q>(_ query: Q.Type, at: Int) -> Bool {
        query is any ListStyleContext.Type
    }
}

struct PlainListStyleContext: ListStyleContext {}

extension StyleContext where Self == PlainListStyleContext {
    static var plainList: PlainListStyleContext {
        .init()
    }
}

struct SidebarListStyleContext: ListStyleContext {}

#if os(macOS)
// TODO: ListStyleContext conformance and matching rules.
struct SystemPreferencesSidebarListStyleContext: StyleContext {}
#endif

extension StyleContext where Self == SidebarListStyleContext {
    static var sidebarList: SidebarListStyleContext {
        .init()
    }
}

struct InsetListStyleContext: ListStyleContext {}

extension StyleContext where Self == InsetListStyleContext {
    static var insetList: InsetListStyleContext {
        .init()
    }
}

struct GroupedListStyleContext: ListStyleContext {}

extension StyleContext where Self == GroupedListStyleContext {
    static var groupedList: GroupedListStyleContext {
        .init()
    }
}

struct InsetGroupedListStyleContext: ListStyleContext {}

extension StyleContext where Self == InsetGroupedListStyleContext {
    static var insetGroupedList: InsetGroupedListStyleContext {
        .init()
    }
}

struct GroupedFormStyleContext: StyleContext {}

extension StyleContext where Self == GroupedFormStyleContext {
    static var groupedForm: GroupedFormStyleContext {
        .init()
    }
}

struct AnyFormStyleContext: StyleContext {}

struct GroupedFormValueStyleContext: StyleContext {}

#if os(macOS)
struct GroupedFormTextFieldStyleContext: StyleContext {}
#endif

struct RadioGroupStyleContext: StyleContext {}

struct GroupedFormLabeledContentStyle: LabeledContentStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline) {
            configuration.label
            Spacer(minLength: 8)
            configuration.content
        }
    }
}

#if os(macOS)
struct GroupedFormTextFieldLabeledContentStyle: LabeledContentStyle {
    @Environment(\.labelsVisibility) private var labelsVisibility

    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline) {
            if labelsVisibility != .hidden {
                VStack(alignment: .leading, spacing: 2.0) {
                    LabelGroup {
                        configuration.label
                    }
                }
            }
            configuration.content
                .multilineTextAlignment(labelsVisibility == .hidden ? .leading : .trailing)
        }
    }
}

struct GroupedFormTextFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<_TextFieldStyleLabel>) -> some View {
        LabeledContent {
            configuration
                .modifier(TextFieldStyleModifier(style: PlainTextFieldStyle()))
        } label: {
            configuration.label
        }
        .labeledContentStyle(GroupedFormTextFieldLabeledContentStyle())
    }
}
#endif

struct ToolbarLabeledContentStyle: LabeledContentStyle {
    // a toolbar shows icons: the content alone, with the label read by accessibility
    func makeBody(configuration: Configuration) -> some View {
        #if os(macOS)
        configuration.content
            .accessibilityLabel(content: { _ in configuration.label })
        #else
        configuration.content
        #endif
    }
}
