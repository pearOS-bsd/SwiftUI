//
//  LazyStack.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).  `LazyVStack` and `LazyHStack` with the layout of the plain stacks: every child is
//  created (they are not lazy yet) and `pinnedViews` does not pin.
//
//  As Apple's, the lazy stacks take all the width (height) offered across their axis.

@_spi(ForSwiftUIOnly)
public import Foundation
public import SwiftUICore

/// A view that arranges its children in a line that grows vertically.
@available(SwiftUI_v2_0, *)
public struct LazyVStack<Content>: View where Content: View {
    var alignment: HorizontalAlignment
    var spacing: CGFloat?
    var content: Content

    public init(
        alignment: HorizontalAlignment = .center,
        spacing: CGFloat? = nil,
        pinnedViews: PinnedScrollableViews = .init(),
        @ViewBuilder content: () -> Content
    ) {
        self.alignment = alignment
        self.spacing = spacing
        self.content = content()
    }

    public var body: some View {
        VStack(alignment: alignment, spacing: spacing) { content }
            .frame(maxWidth: .infinity, alignment: Alignment(horizontal: alignment, vertical: .center))
    }
}

@available(*, unavailable)
extension LazyVStack: Sendable {}

/// A view that arranges its children in a line that grows horizontally.
@available(SwiftUI_v2_0, *)
public struct LazyHStack<Content>: View where Content: View {
    var alignment: VerticalAlignment
    var spacing: CGFloat?
    var content: Content

    public init(
        alignment: VerticalAlignment = .center,
        spacing: CGFloat? = nil,
        pinnedViews: PinnedScrollableViews = .init(),
        @ViewBuilder content: () -> Content
    ) {
        self.alignment = alignment
        self.spacing = spacing
        self.content = content()
    }

    public var body: some View {
        HStack(alignment: alignment, spacing: spacing) { content }
            .frame(maxHeight: .infinity, alignment: Alignment(horizontal: .center, vertical: alignment))
    }
}

@available(*, unavailable)
extension LazyHStack: Sendable {}
