//
//  TabContent.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).  Tab, TabSection and their builder, shown as the tabs of our TabView.
//  Badges, roles and section headers are not drawn.

#if os(macOS)
@_spi(ForSwiftUIOnly)
public import SwiftUICore

@available(SwiftUI_v6_0, *)
@MainActor
@preconcurrency
public protocol TabContent<TabValue> {
    associatedtype TabValue: Hashable where Self.TabValue == Self.Body.TabValue
    associatedtype Body: TabContent
    @TabContentBuilder<Self.TabValue> @MainActor @preconcurrency var body: Self.Body { get }
}

/// Parts that are their own body: the tab view reads them directly.
@available(SwiftUI_v6_0, *)
extension TabContent where Body == Self {
    public var body: Self {
        return primitiveTabBody()
    }
}

private func primitiveTabBody<T>() -> T {
    fatalError("this tab content has no body")
}

struct TabPage {
    var value: AnyHashable
    var content: AnyView
    var label: AnyView
}

@MainActor
protocol PrimitiveTabs {
    func appendTabs(to pages: inout [TabPage])
}

@available(SwiftUI_v6_0, *)
@MainActor
private func collectTabs<C: TabContent>(_ content: C, into pages: inout [TabPage]) {
    if let primitive = content as? any PrimitiveTabs {
        primitive.appendTabs(to: &pages)
    } else if C.Body.self != C.self {
        collectTabs(content.body, into: &pages)
    }
}

@available(SwiftUI_v6_0, *)
public struct TabRole: Hashable, Sendable {
    var name: String

    public static var search: TabRole { .init(name: "search") }
}

@available(SwiftUI_v6_0, *)
public struct Tab<Value, Content, Label> {
    var value: Value
    var role: TabRole?
    var content: Content
    var label: Label
}

@available(SwiftUI_v6_0, *)
extension Tab: TabContent, PrimitiveTabs where Value: Hashable, Content: View, Label: View {
    public typealias TabValue = Value
    public typealias Body = Self
    func appendTabs(to pages: inout [TabPage]) {
        pages.append(TabPage(value: AnyHashable(value), content: AnyView(content), label: AnyView(label)))
    }
}

@available(SwiftUI_v6_0, *)
extension Tab where Value: Hashable, Content: View, Label: View {
    public init(value: Value, role: TabRole?, @ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) {
        self.value = value
        self.role = role
        self.content = content()
        self.label = label()
    }
}

@available(SwiftUI_v6_0, *)
public struct TabSection<Header, Content, Footer, SelectionValue> {
    var header: Header
    var content: Content
    var footer: Footer
}

@available(SwiftUI_v6_0, *)
extension TabSection: TabContent, PrimitiveTabs
where Header: View, Content: TabContent, Footer: View, SelectionValue == Content.TabValue {
    public typealias TabValue = SelectionValue
    public typealias Body = Self
    func appendTabs(to pages: inout [TabPage]) {
        collectTabs(content, into: &pages)
    }
}

@available(SwiftUI_v6_0, *)
extension TabSection where Content: TabContent, SelectionValue: Hashable {
    public init(@TabContentBuilder<SelectionValue> content: () -> Content, @ViewBuilder header: () -> Header)
    where Header: View, Footer == EmptyView {
        self.header = header()
        self.content = content()
        footer = EmptyView()
    }
}

/// Two parts of a tab list, one after the other.
@available(SwiftUI_v6_0, *)
struct TabPair<Value: Hashable, First: TabContent, Second: TabContent>: TabContent, PrimitiveTabs
where First.TabValue == Value, Second.TabValue == Value {
    typealias TabValue = Value
    typealias Body = Self

    var first: First
    var second: Second

    func appendTabs(to pages: inout [TabPage]) {
        collectTabs(first, into: &pages)
        collectTabs(second, into: &pages)
    }
}

@available(SwiftUI_v6_0, *)
@resultBuilder
public struct TabContentBuilder<TabValue> where TabValue: Hashable {
    public struct Content<C>: View where C: TabContent {
        var content: C

        public var body: some View {
            var pages: [TabPage] = []
            collectTabs(content, into: &pages)
            return ForEach(pages, id: \.value) { page in
                page.content
                    .tabItem { page.label }
                    .tag(page.value.base as! C.TabValue)
            }
        }
    }

    public static func buildExpression<C>(_ content: C) -> C where TabValue == C.TabValue, C: TabContent {
        content
    }

    public static func buildPartialBlock<C>(first: C) -> C where TabValue == C.TabValue, C: TabContent {
        first
    }

    public static func buildPartialBlock(
        accumulated: some TabContent<TabValue>,
        next: some TabContent<TabValue>
    ) -> some TabContent<TabValue> {
        TabPair<TabValue, _, _>(first: accumulated, second: next)
    }
}

@available(SwiftUI_v6_0, *)
extension TabView {
    public init<C>(selection: Binding<SelectionValue>, @TabContentBuilder<SelectionValue> content: () -> C)
    where Content == TabContentBuilder<SelectionValue>.Content<C>, C: TabContent {
        self.selection = selection
        self.content = TabContentBuilder<SelectionValue>.Content(content: content())
    }
}

@available(SwiftUI_v6_0, *)
extension TabContent {
    /// Links only.
    public func badge(_ count: Int) -> some TabContent<Self.TabValue> {
        self
    }
}

@available(SwiftUI_v6_0, *)
extension _ConditionalContent: TabContent
where TrueContent: TabContent, FalseContent: TabContent, TrueContent.TabValue == FalseContent.TabValue {
    public typealias TabValue = TrueContent.TabValue
    public typealias Body = Self
}

@available(SwiftUI_v6_0, *)
extension _ConditionalContent
where TrueContent: TabContent, FalseContent: TabContent, TrueContent.TabValue == FalseContent.TabValue {
    public init(storage: Storage) {
        self.init(rowStorage: storage)
    }
}

extension _ConditionalContent: PrimitiveTabs
where TrueContent: TabContent, FalseContent: TabContent, TrueContent.TabValue == FalseContent.TabValue {
    func appendTabs(to pages: inout [TabPage]) {
        switch storage {
        case let .trueContent(content): collectTabs(content, into: &pages)
        case let .falseContent(content): collectTabs(content, into: &pages)
        }
    }
}

@available(SwiftUI_v6_0, *)
extension ForEach: TabContent where Content: TabContent {
    public typealias TabValue = Content.TabValue
    public typealias Body = Self
}

extension ForEach: PrimitiveTabs where Content: TabContent {
    func appendTabs(to pages: inout [TabPage]) {
        for element in data {
            collectTabs(content(element), into: &pages)
        }
    }
}

@available(SwiftUI_v6_0, *)
extension ForEach where Content: TabContent, ID == Data.Element.ID, Data.Element: Identifiable {
    public init<V>(_ data: Data, @TabContentBuilder<V> content: @escaping (Data.Element) -> Content)
    where V == Content.TabValue {
        self.init(data, idGenerator: .keyPath(\Data.Element.id), content: content)
    }
}
#endif
