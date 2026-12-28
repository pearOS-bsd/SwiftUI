// The probe program, one source for both worlds: Apple's SwiftUI (swiftc) and our SwiftUI (ours/Package.swift).
// fonts differ between the two worlds and the point of this probe is layout, state and drawing.
import SwiftUI
import CoreGraphics
import Foundation

nonisolated(unsafe) var layoutLog: [String] = []
func prop(_ v: CGFloat?) -> String { v.map { String(format: "%.2f", Double($0)) } ?? "nil" }
func prop(_ p: ProposedViewSize) -> String { "\(prop(p.width))x\(prop(p.height))" }
func sz(_ s: CGSize) -> String { String(format: "%.2fx%.2f", Double(s.width), Double(s.height)) }

/// A vertical stack written against the public Layout protocol: it records what the engine proposes and where it places.
struct RecordingColumn: Layout {
    var spacing: CGFloat = 6
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        var w: CGFloat = 0, h: CGFloat = 0
        for s in subviews { let z = s.sizeThatFits(.unspecified); w = max(w, z.width); h += z.height }
        h += spacing * CGFloat(max(0, subviews.count - 1))
        layoutLog.append("sizeThatFits proposal=\(prop(proposal)) -> \(sz(CGSize(width: w, height: h)))")
        return CGSize(width: w, height: h)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for (i, s) in subviews.enumerated() {
            let z = s.sizeThatFits(.unspecified)
            s.place(at: CGPoint(x: bounds.minX, y: y), proposal: ProposedViewSize(width: z.width, height: z.height))
            layoutLog.append("place \(i) at \(prop(bounds.minX)),\(prop(y)) size \(sz(z))")
            y += z.height + spacing
        }
    }
}

func rgb(_ r: Double, _ g: Double, _ b: Double) -> Color { Color(.sRGB, red: r, green: g, blue: b, opacity: 1) }

struct Probe: View {
    var body: some View {
        RecordingColumn {
            rgb(1, 0, 0).frame(width: 40, height: 20)
            HStack(spacing: 4) {
                rgb(0, 0.8, 0).frame(width: 16, height: 16)
                rgb(0, 0, 1).frame(width: 20, height: 16)
            }
            RoundedRectangle(cornerRadius: 6).fill(rgb(1, 0.5, 0)).frame(width: 30, height: 12)
            Circle().fill(rgb(0.5, 0, 0.5)).frame(width: 14, height: 14)
        }
        .padding(8)
        .background(rgb(1, 1, 1))
    }
}

/// State that changes between two renders: the view observes it through ObservedObject.
final class Counter: ObservableObject {
    @Published var count = 2
}

struct Bars: View {
    @ObservedObject var model: Counter
    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<model.count, id: \.self) { i in
                rgb(Double(i) / 8, 0.2, 0.6).frame(width: 10, height: CGFloat(10 + 2 * i))
            }
        }.padding(3).background(rgb(1, 1, 1))
    }
}

/// Proposal from outside (100x60), GeometryReader, ZStack alignment, offset, opacity.
struct Geometry: View {
    var body: some View {
        GeometryReader { p in
            let _ = layoutLog.append("geometry \(sz(p.size))")
            ZStack(alignment: .bottomTrailing) {
                rgb(0.2, 0.4, 0.8)
                rgb(1, 1, 0).frame(width: 20, height: 20).offset(x: -4, y: -4).opacity(0.5)
            }
        }
    }
}

struct Gradients: View {
    var body: some View {
        VStack(spacing: 4) {
            Rectangle().fill(LinearGradient(colors: [rgb(1, 0, 0), rgb(0, 0, 1)], startPoint: .leading, endPoint: .trailing)).frame(width: 40, height: 10)
            RoundedRectangle(cornerRadius: 5).stroke(rgb(0, 0.6, 0), lineWidth: 3).frame(width: 40, height: 16)
        }.padding(4).background(rgb(1, 1, 1))
    }
}

extension View {
    /// Records where the view ends up, in the "cells" coordinate space.
    func cell(_ name: String) -> some View {
        background(GeometryReader { p in
            let f = p.frame(in: .named("cells"))
            let _ = layoutLog.append("cell \(name) \(prop(f.minX)),\(prop(f.minY)) \(sz(f.size))")
            Color.clear
        })
    }
}

/// Grid: column widths, a spanning cell, a full row, row and column alignment.
struct Grids: View {
    var body: some View {
        Grid(horizontalSpacing: 4, verticalSpacing: 3) {
            GridRow {
                rgb(1, 0, 0).frame(width: 20, height: 10).cell("g0").gridColumnAlignment(.trailing)
                rgb(0, 0.8, 0).frame(width: 30, height: 14).cell("g1")
            }
            GridRow(alignment: .bottom) {
                rgb(0, 0, 1).frame(width: 36, height: 8).cell("g2")
                rgb(1, 1, 0).frame(width: 8, height: 18).cell("g3")
            }
            GridRow { rgb(0, 0.6, 0.6).frame(height: 6).cell("g4").gridCellColumns(2) }
            rgb(0.5, 0, 0.5).frame(width: 40, height: 4).cell("g5")
        }
        .padding(4).background(rgb(1, 1, 1))
        .coordinateSpace(name: "cells")
    }
}

/// LazyVGrid and LazyHGrid: fixed, flexible and adaptive tracks.
struct LazyGrids: View {
    var body: some View {
        VStack(spacing: 4) {
            LazyVGrid(columns: [GridItem(.fixed(20)), GridItem(.flexible()), GridItem(.adaptive(minimum: 14))], spacing: 2) {
                ForEach(0 ..< 7, id: \.self) { i in rgb(Double(i) / 7, 0.3, 0.7).frame(height: 8).cell("v\(i)") }
            }
            LazyHGrid(rows: [GridItem(.fixed(10)), GridItem(.fixed(10))], spacing: 2) {
                ForEach(0 ..< 5, id: \.self) { i in rgb(0.2, Double(i) / 5, 0.4).frame(width: 12).cell("h\(i)") }
            }
        }
        .padding(4).background(rgb(1, 1, 1))
        .coordinateSpace(name: "cells")
    }
}
