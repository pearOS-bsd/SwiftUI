// Lays every case out in an NSHostingView (no drawing needed) and compares the frames of Apple's
// grids with those of the pearOS grid code.  Exit status 1 when a case differs by more than 0.5 pt.
import SwiftUI
import AppKit

@MainActor var frames: [String: CGRect] = [:]

extension View {
    func rec(_ id: String) -> some View {
        overlay(GeometryReader { proxy in
            let frame = proxy.frame(in: .named("case"))
            let _ = MainActor.assumeIsolated { frames[id] = frame }
            Color.clear
        })
    }
}

/// Proposes a fixed size to its child and puts it at the origin.
struct Proposer: Layout {
    var width: CGFloat?
    var height: CGFloat?
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        CGSize(width: 600, height: 500)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews[0].place(at: bounds.origin, proposal: ProposedViewSize(width: width, height: height))
    }
}

struct Case {
    var name: String
    var view: AnyView
    @MainActor init(_ name: String, _ width: CGFloat?, _ height: CGFloat?, @ViewBuilder _ content: () -> some View) {
        self.name = name
        let body = content().rec("grid")
        view = AnyView(Proposer(width: width, height: height) { body }.coordinateSpace(name: "case"))
    }
}

@MainActor func measure(_ c: Case) -> [String: CGRect] {
    frames = [:]
    let host = NSHostingView(rootView: c.view)
    host.frame = CGRect(x: 0, y: 0, width: 600, height: 500)
    let window = NSWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
    window.contentView = host
    host.layoutSubtreeIfNeeded()
    RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05))
    return frames
}

func text(_ r: CGRect?) -> String {
    guard let r else { return "-" }
    return String(format: "%.1f,%.1f %.1fx%.1f", r.minX, r.minY, r.width, r.height)
}

MainActor.assumeIsolated {
    _ = NSApplication.shared
    let apple = cases(), ours = xcases()
    let only = CommandLine.arguments.dropFirst().first
    // Differences that are understood and listed in README.md; they do not fail the run.
    let known: Set = ["span-flex-300"]
    var same = 0, total = 0, failed = 0
    for (a, b) in zip(apple, ours) where only == nil || a.name == only {
        let fa = measure(a), fb = measure(b)
        let keys = Set(fa.keys).union(fb.keys).sorted()
        let bad = keys.filter { key in
            guard let x = fa[key], let y = fb[key] else { return true }
            return abs(x.minX - y.minX) > 0.5 || abs(x.minY - y.minY) > 0.5
                || abs(x.width - y.width) > 0.5 || abs(x.height - y.height) > 0.5
        }
        total += 1
        if bad.isEmpty, !keys.isEmpty {
            same += 1
            print("SAME \(a.name) (\(keys.count) frames)")
        } else {
            if !known.contains(a.name) { failed += 1 }
            print("\(known.contains(a.name) ? "KNOWN" : "DIFF") \(a.name)")
            for key in keys { print("  \(bad.contains(key) ? "*" : " ") \(key): apple \(text(fa[key]))  ours \(text(fb[key]))") }
        }
    }
    print("SUMMARY: \(same) of \(total) cases identical")
    exit(failed == 0 ? 0 : 1)
}
