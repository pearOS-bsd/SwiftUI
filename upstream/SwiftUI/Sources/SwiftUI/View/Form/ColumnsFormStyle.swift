//
//  ColumnsFormStyle.swift
//  SwiftUI
//
//  Audited for 6.5.4
//  Status: WIP

import Foundation
@_spi(Private) public import SwiftUICore

// MARK: - ColumnsFormStyle

@available(SwiftUI_v4_0, *)
extension FormStyle where Self == ColumnsFormStyle {
    @MainActor
    @preconcurrency
    public static var columns: ColumnsFormStyle {
        .init()
    }
}

/// A non-scrolling form style with a trailing aligned column of labels next to a leading aligned column of
/// values.
@available(SwiftUI_v4_0, *)
@MainActor
@preconcurrency
public struct ColumnsFormStyle: FormStyle {
    nonisolated public init() {}

    @MainActor
    public func makeBody(configuration: ColumnsFormStyle.Configuration) -> some View {
        Group(sections: configuration.content) { sections in
            FormColumnsLayout(spacing: 8) {
                ForEach(sections) { section in
                    section.header
                    section.content
                    section.footer
                }
            }
        }
        .modifier(StyleContextWriter<ColumnsFormStyleContext>())
    }
}

@available(*, unavailable)
extension ColumnsFormStyle: Sendable {}

// MARK: - FormColumnsLayout

/// Rows one below the other, shifted so that their `formDetailLeading` guides line up.  A row without a
/// label has the guide at its leading edge and so starts in the value column.
private struct FormColumnsLayout: Layout {
    var spacing: CGFloat

    private func rows(_ proposal: ProposedViewSize, _ subviews: Subviews) -> [(offset: CGFloat, size: CGSize, proposal: ProposedViewSize)] {
        let guides = subviews.map { $0.dimensions(in: .unspecified)[.formDetailLeading] }
        let column = guides.max() ?? 0
        return zip(subviews, guides).map { subview, guide in
            let offset = column - guide
            let inner = ProposedViewSize(width: proposal.width.map { max(0, $0 - offset) }, height: nil)
            return (offset, subview.sizeThatFits(inner), inner)
        }
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = rows(proposal, subviews)
        let width = rows.map { $0.offset + $0.size.width }.max() ?? 0
        let height = rows.reduce(0) { $0 + $1.size.height } + spacing * CGFloat(max(0, rows.count - 1))
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for (subview, row) in zip(subviews, rows(ProposedViewSize(width: bounds.width, height: bounds.height), subviews)) {
            subview.place(at: CGPoint(x: bounds.minX + row.offset, y: y), proposal: row.proposal)
            y += row.size.height + spacing
        }
    }
}

// MARK: - ColumnarLabeledContentStyle

struct ColumnarLabeledContentStyle: LabeledContentStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            configuration.label.staticIf(_SemanticFeature_v3.self) {
                $0.layoutPriority(1)
            }
            Spacer()
                .frame(width: 8)
                .alignmentGuide(.formDetailLeading) { $0[.trailing] }
            configuration.content
        }
    }
}

// MARK: - ColumnsFormStyleContext

struct ColumnsFormStyleContext: StyleContext {}

#if os(macOS)
// MARK: - ColumnsFormTextFieldStyle

/// A text field in a columns form shows its label in the label column.
struct ColumnsFormTextFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<_TextFieldStyleLabel>) -> some View {
        LabeledContent {
            configuration
                .modifier(TextFieldStyleModifier(style: AutomaticBorderTextFieldStyle()))
        } label: {
            configuration.label
        }
        .labeledContentStyle(ColumnarLabeledContentStyle())
    }
}
#endif
