// Hosts every case in a window and prints where the marked views are, for Apple's containers and for
// the pearOS ones (both on Apple's SwiftUI and AppKit).  Differences are reported, not judged: the exit
// status is 1 only when a view that Apple shows is missing from ours.
import SwiftUI
import AppKit

final class MarkView: NSView {
    var name = ""
}

struct Mark: NSViewRepresentable {
    var name: String
    func makeNSView(context: Context) -> MarkView { MarkView() }
    func updateNSView(_ view: MarkView, context: Context) { view.name = name }
}

extension View {
    func mark(_ name: String) -> some View { background(Mark(name: name)) }
}

@MainActor func collect(_ view: NSView, in root: NSView, into result: inout [String: CGRect]) {
    if let mark = view as? MarkView, !mark.isHiddenOrHasHiddenAncestor, mark.window != nil {
        result[mark.name] = mark.convert(mark.bounds, to: root)
    }
    for child in view.subviews { collect(child, in: root, into: &result) }
}

@MainActor func tree(_ view: NSView, _ depth: Int) {
    let frame = view.frame
    print("\(String(repeating: " ", count: depth))\(type(of: view)) \(Int(frame.minX)),\(Int(frame.minY)) \(Int(frame.width))x\(Int(frame.height))")
    for child in view.subviews where depth < 14 { tree(child, depth + 1) }
}

@MainActor func measure(_ view: AnyView) -> [String: CGRect] {
    let host = NSHostingView(rootView: view.frame(width: 600, height: 400))
    host.frame = CGRect(x: 0, y: 0, width: 600, height: 400)
    let window = NSWindow(contentRect: host.frame, styleMask: [.titled], backing: .buffered, defer: false)
    window.contentView = host
    window.orderFrontRegardless()
    for _ in 0 ..< 5 {
        host.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.1))
    }
    if ProcessInfo.processInfo.environment["TREE"] != nil { tree(window.contentView!.superview ?? host, 0) }
    var result: [String: CGRect] = [:]
    collect(host, in: host, into: &result)
    window.orderOut(nil)
    return result
}

func text(_ r: CGRect?) -> String {
    guard let r else { return "-" }
    return String(format: "%.1f,%.1f %.1fx%.1f", r.minX, r.minY, r.width, r.height)
}

MainActor.assumeIsolated {
    _ = NSApplication.shared
#if USE_OUR_SWIFTUI
    // One case per run when named: a crash then does not hide the others.
    let only = CommandLine.arguments.dropFirst().first
    for (name, view) in cases() where only == nil || only == name {
        let frames = measure(view)
        print("CASE \(name)")
        for key in frames.keys.sorted() { print("    \(key): \(text(frames[key]))") }
    }
#else
    var missing = 0
    for ((name, apple), (_, ours)) in zip(cases(), xcases()) {
        let a = measure(apple), b = measure(ours)
        print("CASE \(name)")
        for key in Set(a.keys).union(b.keys).sorted() {
            if a[key] != nil, b[key] == nil { missing += 1 }
            print("  \(a[key] == b[key] ? " " : "*") \(key): apple \(text(a[key]))  ours \(text(b[key]))")
        }
    }
    exit(missing == 0 ? 0 : 1)
#endif
}
