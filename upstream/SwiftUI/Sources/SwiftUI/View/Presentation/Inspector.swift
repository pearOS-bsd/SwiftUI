//
//  Inspector.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).  `View.inspector` for macOS: a column at the trailing edge.  Apple's is an item of
//  an NSSplitViewController; this one is laid out in the view graph, so it cannot be resized by dragging and has no
//  material behind it.

#if os(macOS)

@_spi(ForSwiftUIOnly)
public import SwiftUICore

@available(SwiftUI_v5_0, *)
extension View {
    nonisolated public func inspector<V>(
        isPresented: Binding<Bool>,
        @ViewBuilder content: () -> V
    ) -> some View where V: View {
        modifier(InspectorModifier(isPresented: isPresented, column: content()))
    }
}

private struct InspectorModifier<Column: View>: ViewModifier {
    @Binding var isPresented: Bool
    var column: Column
    @State private var width: CGFloat?

    func body(content: Content) -> some View {
        HStack(spacing: 0) {
            content.frame(maxWidth: .infinity, maxHeight: .infinity)
            if isPresented {
                // 270 pt, the separator included: measured on Apple's (tests/names)
                column
                    .onPreferenceChange(InspectorWidthKey.self) { width = $0 }
                    .frame(width: width ?? 270)
                    .frame(maxHeight: .infinity)
                    .overlay(Divider(), alignment: .leading)
            }
        }
    }
}

#endif
