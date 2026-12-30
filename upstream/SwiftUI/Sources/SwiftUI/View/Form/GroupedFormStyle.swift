//
//  GroupedFormStyle.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).  Numbers measured against Apple's SwiftUI on macOS 26.7.2.

@_spi(ForSwiftUIOnly)
public import SwiftUICore

// MARK: - GroupedFormStyle

/// A form style with grouped rows.
@available(SwiftUI_v4_0, *)
public struct GroupedFormStyle: FormStyle {
    nonisolated public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        GroupedForm(content: configuration.content)
            .labeledContentStyle(GroupedFormLabeledContentStyle())
            .modifier(StyleContextWriter<GroupedFormStyleContext>())
    }
}

@available(SwiftUI_v4_0, *)
extension FormStyle where Self == GroupedFormStyle {
    @MainActor
    @preconcurrency
    public static var grouped: GroupedFormStyle { .init() }
}

private struct GroupedForm: View {
    var content: FormStyleConfiguration.Content

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.scrollContentBackgroundVisibility) private var backgroundVisibility

    private var background: Color {
        guard backgroundVisibility != .hidden else { return .clear }
        return colorScheme == .dark ? Color(.sRGB, white: 0.118, opacity: 1) : .white
    }

    var body: some View {
        ScrollView {
            Group(sections: content) { sections in
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(sections.indices, id: \.self) { index in
                        section(sections[index], isFirst: index == 0)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
        }
        .background(background)
    }

    @ViewBuilder
    private func section(_ section: SectionConfiguration, isFirst: Bool) -> some View {
        let header = section.header
        let footer = section.footer
        let rows = section.content
        let fill = Color.primary.opacity(colorScheme == .dark ? 0.06 : 0.032)
        let line = Color.primary.opacity(0.06)

        Color.clear.frame(height: isFirst ? 20 : (header.isEmpty ? 10 : 30))
        if !header.isEmpty {
            ForEach(header) { item in
                item.padding(.horizontal, 10)
            }
            Color.clear.frame(height: 10)
        }
        if !rows.isEmpty {
            VStack(spacing: 0) {
                ForEach(rows) { item in
                    ContainerRowLayout(leading: 10, trailing: 10, top: 10, bottom: 10, minHeight: 36) {
                        item
                    }
                    if item.id != rows.last?.id {
                        line.frame(height: 1).padding(.horizontal, 10)
                    }
                }
            }
            .background(RoundedRectangle(cornerRadius: 12).fill(fill))
        }
        if !footer.isEmpty {
            Color.clear.frame(height: 10)
            ForEach(footer) { item in
                item.padding(.horizontal, 10)
            }
        }
    }
}
