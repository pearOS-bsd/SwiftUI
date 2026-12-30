//
//  TabViewStyle.swift
//  SwiftUI
//
//  Added for pearOS (BSD-2-Clause): tab view styles.  Our TabView shows a tab bar, which is what the tab bar only style asks for.

public import SwiftUICore

@available(SwiftUI_v1_0, *)
public protocol TabViewStyle {}

@available(SwiftUI_v6_0, *)
public struct TabBarOnlyTabViewStyle: TabViewStyle, Sendable {
    public init() {}
}

@available(SwiftUI_v1_0, *)
public struct DefaultTabViewStyle: TabViewStyle, Sendable {
    public init() {}
}

@available(SwiftUI_v6_0, *)
extension TabViewStyle where Self == TabBarOnlyTabViewStyle {
    public static var tabBarOnly: TabBarOnlyTabViewStyle { .init() }
}

@available(SwiftUI_v1_0, *)
extension TabViewStyle where Self == DefaultTabViewStyle {
    public static var automatic: DefaultTabViewStyle { .init() }
}

@available(SwiftUI_v1_0, *)
extension View {
    nonisolated public func tabViewStyle<S>(_ style: S) -> some View where S: TabViewStyle {
        modifier(EmptyModifier())
    }

    /// Our scroll indicators are always drawn over the content.
    nonisolated public func scrollIndicatorsAlwaysOverlayContent(_ overlay: Bool) -> some View {
        modifier(EmptyModifier())
    }
}
