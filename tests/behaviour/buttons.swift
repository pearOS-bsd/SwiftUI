// Heights of bordered buttons whose label is taller than a line of text (compare Apple's and ours).
import AppKit
import SwiftUI

for size in [ControlSize.mini, .small, .regular, .large] {
    var line = "\(size):"
    for height in [10, 14, 16, 18, 20, 22, 24, 26, 30, 40] as [CGFloat] {
        let button = Button {} label: { Color.clear.frame(width: 20, height: height) }.controlSize(size)
        line += " \(Int(height))=\(NSHostingView(rootView: button).fittingSize.height)"
    }
    print(line)
}
for (name, font) in [("title", Font.title), ("largeTitle", .largeTitle)] {
    print(name, NSHostingView(rootView: Button("Button") {}.font(font)).fittingSize)
}
