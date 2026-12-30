//
//  ContentMargins.swift
//  SwiftUI
//
//  Added for pearOS (BSD-2-Clause): margins of the content of scroll views.  The default length of a `nil` margin
//  is not measured against Apple's.

public import Foundation
public import SwiftUICore

/// The placement of margins.
@available(SwiftUI_v5_0, *)
public struct ContentMarginPlacement {
    enum Role {
        case automatic, scrollContent, scrollIndicators
    }

    var role: Role

    public static var automatic: ContentMarginPlacement { ContentMarginPlacement(role: .automatic) }
    public static var scrollContent: ContentMarginPlacement { ContentMarginPlacement(role: .scrollContent) }
    public static var scrollIndicators: ContentMarginPlacement { ContentMarginPlacement(role: .scrollIndicators) }
}

@available(*, unavailable)
extension ContentMarginPlacement: Sendable {}

private struct ScrollContentMarginsKey: EnvironmentKey {
    static var defaultValue: EdgeInsets { EdgeInsets() }
}

extension EnvironmentValues {
    var scrollContentMargins: EdgeInsets {
        get { self[ScrollContentMarginsKey.self] }
        set { self[ScrollContentMarginsKey.self] = newValue }
    }
}

@available(SwiftUI_v5_0, *)
extension View {
    nonisolated public func contentMargins(_ edges: Edge.Set = .all, _ insets: EdgeInsets, for placement: ContentMarginPlacement = .automatic) -> some View {
        let applies = placement.role != .scrollIndicators
        return transformEnvironment(\.scrollContentMargins) { value in
            guard applies else { return }
            if edges.contains(.top) { value.top = insets.top }
            if edges.contains(.leading) { value.leading = insets.leading }
            if edges.contains(.bottom) { value.bottom = insets.bottom }
            if edges.contains(.trailing) { value.trailing = insets.trailing }
        }
    }

    nonisolated public func contentMargins(_ edges: Edge.Set = .all, _ length: CGFloat?, for placement: ContentMarginPlacement = .automatic) -> some View {
        let length = length ?? 16
        return contentMargins(edges, EdgeInsets(top: length, leading: length, bottom: length, trailing: length), for: placement)
    }

    nonisolated public func contentMargins(_ length: CGFloat, for placement: ContentMarginPlacement = .automatic) -> some View {
        contentMargins(.all, length, for: placement)
    }
}
