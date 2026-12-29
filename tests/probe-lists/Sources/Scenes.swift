// Scenes for ScrollView, List and Form.  One source for Apple's SwiftUI and ours; every view of interest reports
// its frame in the coordinate space of the scene, so the two implementations are compared number by number.
import SwiftUI
import Foundation

nonisolated(unsafe) var frames: [String: CGRect] = [:]

func rgb(_ r: Double, _ g: Double, _ b: Double) -> Color { Color(.sRGB, red: r, green: g, blue: b, opacity: 1) }

extension View {
    func rec(_ name: String) -> some View {
        background(GeometryReader { p in
            let _ = (frames[name] = p.frame(in: .named("root")))
            Color.clear
        })
    }
}

func box(_ name: String, _ w: CGFloat?, _ h: CGFloat?, _ c: Color = rgb(0.2, 0.5, 0.9)) -> some View {
    c.frame(width: w, height: h).rec(name)
}

struct Scene0 {
    let name: String
    let size: CGSize
    let view: AnyView
    init(_ name: String, _ w: CGFloat, _ h: CGFloat, _ view: some View) {
        self.name = name
        size = CGSize(width: w, height: h)
        self.view = AnyView(view.frame(width: w, height: h, alignment: .topLeading).coordinateSpace(name: "root"))
    }
}

@MainActor var scrollScenes: [Scene0] {
    [
        Scene0("scroll-two", 200, 100, ScrollView { box("a", 40, 20); box("b", 60, 30) }.rec("scroll")),
        Scene0("scroll-tall", 200, 100, ScrollView { box("a", nil, 300) }.rec("scroll")),
        Scene0("scroll-narrow", 200, 100, ScrollView { box("a", 40, 300) }.rec("scroll")),
        Scene0("scroll-flex", 200, 100, ScrollView { box("a", nil, nil) }.rec("scroll")),
        Scene0("scroll-h", 200, 100, ScrollView(.horizontal) { box("a", 40, 20); box("b", 60, 30) }.rec("scroll")),
        Scene0("scroll-h-wide", 200, 100, ScrollView(.horizontal) { box("a", 500, nil) }.rec("scroll")),
        Scene0("scroll-both-small", 200, 100, ScrollView([.horizontal, .vertical]) { box("a", 40, 20) }.rec("scroll")),
        Scene0("scroll-both-big", 200, 100, ScrollView([.horizontal, .vertical]) { box("a", 400, 300) }.rec("scroll")),
        Scene0("scroll-fixed", 200, 200, VStack(spacing: 0) { ScrollView { box("a", 40, 20) }.fixedSize().rec("scroll"); box("after", 10, 10) }.rec("stack")),
        Scene0("scroll-in-hstack", 200, 100, HStack(spacing: 0) { ScrollView { box("a", 40, 20) }.rec("scroll"); box("after", 10, 10) }),
        Scene0("scroll-inner", 200, 200, ScrollView { VStack(alignment: .leading, spacing: 4) { box("a", 30, 20); box("b", 50, 20) }.rec("inner") }.rec("scroll")),
        Scene0("scroll-geometry", 200, 100, ScrollView { GeometryReader { _ in Color.clear }.rec("a") }.rec("scroll")),
    ]
}

struct ThreeRows: View {
    var body: some View {
        box("r0", nil, 20)
        box("r1", 50, 30)
        box("r2", 60, 8)
    }
}

struct Sections: View {
    var body: some View {
        Section {
            box("r0", 50, 20)
            box("r1", 50, 20)
        } header: {
            box("h0", 40, 10)
        } footer: {
            box("f0", 40, 10)
        }
        Section {
            box("r2", 50, 20)
        } header: {
            box("h1", 40, 10)
        }
    }
}

struct TwoSections: View {
    var body: some View {
        Section {
            box("r0", 50, 20)
        } header: {
            box("h0", 40, 10)
        }
        Section {
            box("r1", 50, 8)
        } header: {
            box("h1", 40, 10)
        }
        Section {
            box("r2", 50, 40)
        }
    }
}

struct LongRows: View {
    var body: some View {
        ForEach(0..<20, id: \.self) { i in box("r\(i + 10)", nil, 20) }
    }
}

@MainActor var listScenes: [Scene0] {
    [
        Scene0("list-two-sections", 200, 300, List { TwoSections() }.rec("list")),
        Scene0("list-two-sections-plain", 200, 300, List { TwoSections() }.listStyle(.plain).rec("list")),
        Scene0("list-two-sections-sidebar", 200, 300, List { TwoSections() }.listStyle(.sidebar).rec("list")),
        Scene0("list-long", 200, 120, List { LongRows() }.rec("list")),
        Scene0("list-default", 200, 200, List { ThreeRows() }.rec("list")),
        Scene0("list-plain", 200, 200, List { ThreeRows() }.listStyle(.plain).rec("list")),
        Scene0("list-inset", 200, 200, List { ThreeRows() }.listStyle(.inset).rec("list")),
        Scene0("list-sidebar", 200, 200, List { ThreeRows() }.listStyle(.sidebar).rec("list")),
        Scene0("list-bordered", 200, 200, List { ThreeRows() }.listStyle(.bordered).rec("list")),
        Scene0("list-sections", 200, 300, List { Sections() }.rec("list")),
        Scene0("list-sections-plain", 200, 300, List { Sections() }.listStyle(.plain).rec("list")),
        Scene0("list-sections-inset", 200, 300, List { Sections() }.listStyle(.inset).rec("list")),
        Scene0("list-sections-sidebar", 200, 300, List { Sections() }.listStyle(.sidebar).rec("list")),
    ]
}

@MainActor var formScenes: [Scene0] {
    [
        Scene0("form-grouped-two", 300, 300, Form { TwoSections() }.formStyle(.grouped).rec("form")),
        Scene0("form-columns-two", 300, 300, Form { TwoSections() }.rec("form")),
        Scene0("form-columns-wide", 300, 200, Form {
            box("r0", nil, 20)
            LabeledContent { box("v1", nil, 20) } label: { box("l1", 40, 8) }
        }.rec("form")),
        Scene0("form-columns", 300, 200, Form {
            box("r0", 50, 20)
            LabeledContent { box("v1", 60, 20) } label: { box("l1", 40, 20) }
            LabeledContent { box("v2", 30, 20) } label: { box("l2", 80, 20) }
        }.rec("form")),
        Scene0("form-columns-sections", 300, 300, Form { Sections() }.rec("form")),
        Scene0("form-grouped", 300, 300, Form {
            box("r0", 50, 20)
            LabeledContent { box("v1", 60, 20) } label: { box("l1", 40, 20) }
            LabeledContent { box("v2", 30, 20) } label: { box("l2", 80, 20) }
        }.formStyle(.grouped).rec("form")),
        Scene0("form-grouped-sections", 300, 300, Form { Sections() }.formStyle(.grouped).rec("form")),
    ]
}

// MARK: - ScrollViewReader

struct Reader<Content: View>: View {
    var go: (ScrollViewProxy) -> Void
    @ViewBuilder var content: Content
    var body: some View {
        ScrollViewReader { proxy in
            content.onAppear { go(proxy) }
        }
    }
}

struct Numbers: View {
    var prefix = "n"
    var count = 20
    var body: some View {
        VStack(spacing: 0) {
            ForEach(0 ..< count, id: \.self) { i in box("\(prefix)\(i)", 40, 20) }
        }
    }
}

@MainActor var readerScenes: [Scene0] {
    func one(_ name: String, _ go: @escaping (ScrollViewProxy) -> Void) -> Scene0 {
        Scene0(name, 200, 100, Reader(go: go) { ScrollView { Numbers() } })
    }
    return [
        one("reader-top") { $0.scrollTo(10, anchor: .top) },
        one("reader-center") { $0.scrollTo(10, anchor: .center) },
        one("reader-bottom") { $0.scrollTo(10, anchor: .bottom) },
        one("reader-unit") { $0.scrollTo(10, anchor: UnitPoint(x: 0.5, y: 0.25)) },
        one("reader-nil-below") { $0.scrollTo(10) },
        one("reader-nil-visible") { $0.scrollTo(2) },
        one("reader-nil-partly") { $0.scrollTo(5) },
        one("reader-nil-above") { $0.scrollTo(15, anchor: .top); let p = $0; DispatchQueue.main.async { p.scrollTo(3) } },
        one("reader-clamp") { $0.scrollTo(19, anchor: .top) },
        one("reader-first") { $0.scrollTo(0, anchor: .bottom) },
        one("reader-missing") { $0.scrollTo(99, anchor: .top) },
        one("reader-wrong-type") { $0.scrollTo("10", anchor: .top) },
        Scene0("reader-id", 200, 100, Reader(go: { $0.scrollTo("b", anchor: .top) }) {
            ScrollView { VStack(spacing: 0) {
                box("a", 40, 150)
                box("b", 40, 30).id("b")
                box("c", 40, 150)
            } }
        }),
        Scene0("reader-id-modified", 200, 100, Reader(go: { $0.scrollTo("b", anchor: .top) }) {
            ScrollView { VStack(spacing: 0) {
                box("a", 40, 150)
                box("b", 40, 30).id("b").padding(10)
                box("c", 40, 150)
            } }
        }),
        Scene0("reader-h", 200, 100, Reader(go: { $0.scrollTo(7, anchor: .center) }) {
            ScrollView(.horizontal) { HStack(spacing: 0) {
                ForEach(0 ..< 20, id: \.self) { i in box("h\(i)", 30, 20) }
            } }
        }),
        Scene0("reader-two", 200, 100, Reader(go: { $0.scrollTo(10, anchor: .top) }) {
            HStack(spacing: 0) {
                ScrollView { Numbers(prefix: "l") }
                ScrollView { Numbers(prefix: "r") }
            }
        }),
        Scene0("reader-nested", 200, 100, Reader(go: { $0.scrollTo("x6", anchor: .top) }) {
            ScrollView { VStack(spacing: 0) {
                box("above", 40, 80)
                ScrollView { VStack(spacing: 0) {
                    ForEach(0 ..< 10, id: \.self) { i in box("x\(i)", 40, 20).id("x\(i)") }
                } }.frame(height: 80)
                box("below", 40, 200)
            } }
        }),
        Scene0("reader-list", 200, 100, Reader(go: { $0.scrollTo(10, anchor: .top) }) {
            List(0 ..< 20, id: \.self) { i in box("t\(i)", 40, 20) }
        }),
    ]
}

// MARK: - Lazy stacks

@MainActor var moreScenes: [Scene0] {
    [
        Scene0("lazy-v", 200, 100, LazyVStack { box("a", 40, 20); box("b", 60, 30) }.rec("stack")),
        Scene0("lazy-v-leading", 200, 100, LazyVStack(alignment: .leading, spacing: 4) { box("a", 40, 20); box("b", 60, 30) }.rec("stack")),
        Scene0("lazy-h", 200, 100, LazyHStack { box("a", 40, 20); box("b", 60, 30) }.rec("stack")),
        Scene0("lazy-h-top", 200, 100, LazyHStack(alignment: .top, spacing: 4) { box("a", 40, 20); box("b", 60, 30) }.rec("stack")),
        Scene0("lazy-v-scroll", 200, 100, ScrollView { LazyVStack(spacing: 0) { box("a", 40, 20); box("b", 60, 30) }.rec("stack") }),
    ]
}
