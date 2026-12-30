// Names that Calculator and Font Book import: what can be read without a pointer or a panel.
import AppKit
import SwiftUI
import UniformTypeIdentifiers

var seen: [String: String] = [:]

struct Note: FileDocument {
    static var readableContentTypes: [UTType] { [.plainText] }
    init() {}
    init(configuration: ReadConfiguration) throws {}
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data())
    }
}

struct Root: View {
    var body: some View {
        VStack(spacing: 8) {
            Text("keys").onModifierKeysChanged { old, new in
                seen["modifier keys"] = "\(old.rawValue) \(new.rawValue)"
            }
            List {
                Text("one").listRowSeparator(.hidden).listItemTint(.monochrome)
                Text("two").listRowSeparatorTint(.red).listItemTint(Color.green)
            }
            .frame(height: 80)
            Color.clear
                .inspector(isPresented: .constant(true)) {
                    GeometryReader { geometry in
                        Color.blue
                            .onAppear { seen["inspector column"] = "\(Int(geometry.size.width))" }
                            // ours takes the width one frame after the column appears
                            .onChange(of: geometry.size.width) { _, width in
                                seen["inspector column"] = "\(Int(width))"
                            }
                    }
                    .inspectorColumnWidth(200)
                }
                .frame(height: 40)
        }
        .frame(width: 400)
    }
}

func subviews(_ view: NSView) -> [NSView] {
    view.subviews + view.subviews.flatMap(subviews)
}

let app = NSApplication.shared
app.setActivationPolicy(.regular)
let host = NSHostingView(rootView: Root())
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 400, height: 300),
                      styleMask: [.titled], backing: .buffered, defer: false)
window.contentView = host
window.makeKeyAndOrderFront(nil)

DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
    print("modifier keys: \(seen["modifier keys"] ?? "-")")
    print("inspector column: \(seen["inspector column"] ?? "-")")
    let box = Rectangle().scale(0.5).path(in: CGRect(x: 0, y: 0, width: 100, height: 40)).boundingRect
    print("scaled shape: \(box)")
    print("drop proposal: \(DropProposal(operation: .move).operation)")
    print("writable as readable: \(Note.writableContentTypes == Note.readableContentTypes)")
    print("pinch delta: \(MagnificationGesture().minimumScaleDelta)")
    print("rectangle corners: \(Rectangle().corners(in: CGSize(width: 10, height: 10)) != nil)")
    exit(0)
}
app.run()
