//
//  ContainerRow.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).  A row of List and of the grouped Form.

import Foundation
@_spi(ForSwiftUIOnly)
import SwiftUICore

/// Gives its content the row width minus the margins and centers it between `top` and `bottom`.
struct ContainerRowLayout: Layout {
    var leading: CGFloat
    var trailing: CGFloat
    var top: CGFloat
    var bottom: CGFloat
    var minHeight: CGFloat

    private func inner(_ width: CGFloat?) -> ProposedViewSize {
        ProposedViewSize(width: width.map { max(0, $0 - leading - trailing) }, height: nil)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let size = subviews.first?.sizeThatFits(inner(proposal.width)) ?? .zero
        return CGSize(
            width: proposal.width ?? size.width + leading + trailing,
            height: max(minHeight, size.height + top + bottom)
        )
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let subview = subviews.first else { return }
        let proposed = inner(bounds.width)
        let size = subview.sizeThatFits(proposed)
        let free = bounds.height - top - bottom - size.height
        subview.place(
            at: CGPoint(x: bounds.minX + leading, y: bounds.minY + top + free / 2),
            proposal: proposed
        )
    }
}
