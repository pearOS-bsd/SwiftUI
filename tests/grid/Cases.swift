// Grid test cases, written once. build.sh makes a second copy whose names carry an X prefix, which
// resolves to the pearOS grid code compiled against the same (Apple) SwiftUI.
import SwiftUI

func box(_ w: CGFloat, _ h: CGFloat, _ id: String) -> some View { Color.red.frame(width: w, height: h).rec(id) }
func flex(_ id: String) -> some View { Color.blue.rec(id) }
func words(_ s: String, _ id: String) -> some View { Text(s).font(.system(size: 13)).rec(id) }

@MainActor func cases() -> [Case] {
    [
        Case("basic", nil, nil) { Grid { GridRow { box(10, 10, "a"); box(30, 12, "b") }; GridRow { box(40, 8, "c"); box(6, 20, "d") } } },
        Case("basic-in-300x200", 300, 200) { Grid { GridRow { box(10, 10, "a"); box(30, 12, "b") }; GridRow { box(40, 8, "c"); box(6, 20, "d") } } },
        Case("text-spacing", nil, nil) { Grid { GridRow { words("alpha", "a"); words("be", "b") }; GridRow { words("c", "c"); box(20, 20, "d") } } },
        Case("align-topLeading", nil, nil) { Grid(alignment: .topLeading, horizontalSpacing: 4, verticalSpacing: 6) { GridRow { box(10, 10, "a"); box(30, 30, "b") }; GridRow { box(40, 8, "c"); box(6, 20, "d") } } },
        Case("row-alignment", nil, nil) { Grid { GridRow(alignment: .bottom) { box(10, 10, "a"); box(30, 30, "b") }; GridRow(alignment: .top) { box(40, 8, "c"); box(6, 20, "d") } } },
        Case("flex-200x100", 200, 100) { Grid { GridRow { flex("a"); box(30, 10, "b") }; GridRow { flex("c"); flex("d") } } },
        Case("flex-nil", nil, nil) { Grid { GridRow { flex("a"); box(30, 10, "b") }; GridRow { flex("c"); flex("d") } } },
        Case("divider", 200, nil) { Grid { GridRow { box(10, 10, "a"); box(30, 12, "b") }; Divider().rec("div"); GridRow { box(40, 8, "c"); box(6, 20, "d") } } },
        Case("divider-nil", nil, nil) { Grid { GridRow { box(10, 10, "a"); box(30, 12, "b") }; Divider().rec("div"); GridRow { box(40, 8, "c"); box(6, 20, "d") } } },
        Case("divider-unsized", 200, nil) { Grid { GridRow { box(10, 10, "a"); box(30, 12, "b") }; Divider().rec("div").gridCellUnsizedAxes(.horizontal); GridRow { box(40, 8, "c"); box(6, 20, "d") } } },
        Case("fullrow-wide", nil, nil) { Grid { GridRow { box(10, 10, "a"); box(30, 12, "b") }; box(120, 10, "w"); GridRow { box(40, 8, "c"); box(6, 20, "d") } } },
        Case("fullrow-flex-200x200", 200, 200) { Grid { GridRow { box(10, 10, "a"); box(30, 12, "b") }; flex("w"); GridRow { box(40, 8, "c"); box(6, 20, "d") } } },
        Case("span", nil, nil) { Grid { GridRow { box(10, 10, "a"); box(30, 12, "b") }; GridRow { box(100, 8, "c").gridCellColumns(2) }; GridRow { box(20, 8, "e"); box(6, 6, "f") } } },
        Case("span-flex-200", 200, nil) { Grid { GridRow { box(10, 10, "a"); box(30, 12, "b"); box(20, 10, "g") }; GridRow { flex("c").frame(height: 10).gridCellColumns(2); box(6, 6, "f") } } },
        Case("anchor", nil, nil) { Grid { GridRow { box(10, 10, "a").gridCellAnchor(.bottomTrailing); box(30, 30, "b") }; GridRow { box(40, 8, "c"); box(6, 20, "d").gridCellAnchor(UnitPoint(x: 0.25, y: 0)) } } },
        Case("column-alignment", nil, nil) { Grid { GridRow { box(10, 10, "a").gridColumnAlignment(.trailing); box(30, 12, "b") }; GridRow { box(40, 8, "c"); box(6, 20, "d").gridColumnAlignment(.leading) } } },
        Case("unsized-vertical", nil, nil) { Grid { GridRow { box(10, 10, "a"); flex("b").frame(width: 5).gridCellUnsizedAxes(.vertical) }; GridRow { box(40, 8, "c"); box(6, 20, "d") } } },
        Case("ragged", nil, nil) { Grid { GridRow { box(10, 10, "a") }; GridRow { box(40, 8, "c"); box(6, 20, "d"); box(9, 9, "e") }; GridRow { box(12, 8, "f"); box(6, 6, "g") } } },
        Case("minmax-200", 200, nil) { Grid { GridRow { flex("a").frame(minWidth: 20, maxWidth: 60).frame(height: 10); flex("b").frame(height: 10) } } },
        Case("minmax-three-90", 90, nil) { Grid { GridRow { box(60, 10, "a"); flex("b").frame(height: 10); flex("c").frame(minWidth: 25).frame(height: 10) } } },
        Case("wrap-150", 150, nil) { Grid { GridRow { words("name", "a"); words("a rather long description that has to wrap onto lines", "b") }; GridRow { words("x", "c"); words("y", "d") } } },
        Case("baseline", nil, nil) { Grid(alignment: .leadingFirstTextBaseline) { GridRow { words("small", "a"); Text("BIG").font(.system(size: 30)).rec("b") } } },
        Case("rows-100-height", nil, 100) { Grid { GridRow { flex("a").frame(width: 10) }; GridRow { box(10, 20, "b") }; GridRow { flex("c").frame(width: 10).frame(maxHeight: 15) } } },

        Case("v3flex", 200, 200) { LazyVGrid(columns: [GridItem(), GridItem(), GridItem()]) { ForEach(0 ..< 5) { box(10, CGFloat(10 + $0 * 3), "i\($0)") } } },
        Case("vmixed", 300, 200) { LazyVGrid(columns: [GridItem(.fixed(40)), GridItem(.flexible(minimum: 50, maximum: 80)), GridItem()]) { ForEach(0 ..< 4) { flex("i\($0)").frame(height: 10) } } },
        Case("vadaptive", 200, 200) { LazyVGrid(columns: [GridItem(.adaptive(minimum: 40))]) { ForEach(0 ..< 7) { flex("i\($0)").frame(height: 10) } } },
        Case("vadaptive-max", 200, 200) { LazyVGrid(columns: [GridItem(.adaptive(minimum: 30, maximum: 35))]) { ForEach(0 ..< 7) { flex("i\($0)").frame(height: 10) } } },
        Case("vadaptive-fixed", 250, 200) { LazyVGrid(columns: [GridItem(.fixed(50)), GridItem(.adaptive(minimum: 40), spacing: 2), GridItem()]) { ForEach(0 ..< 9) { flex("i\($0)").frame(height: 10) } } },
        Case("vnil", nil, nil) { LazyVGrid(columns: [GridItem(), GridItem()]) { ForEach(0 ..< 3) { flex("i\($0)").frame(height: 10) } } },
        Case("vnil-adaptive", nil, nil) { LazyVGrid(columns: [GridItem(.adaptive(minimum: 40))]) { ForEach(0 ..< 3) { flex("i\($0)").frame(height: 10) } } },
        Case("valign", 200, 200) { LazyVGrid(columns: [GridItem(alignment: .topLeading), GridItem(alignment: .bottomTrailing), GridItem()]) { box(10, 30, "a"); box(10, 10, "b"); box(10, 10, "c"); box(10, 10, "d") } },
        Case("vleading-max", 300, 200) { LazyVGrid(columns: [GridItem(.flexible(maximum: 40)), GridItem(.flexible(maximum: 40))], alignment: .leading) { flex("a").frame(height: 10); box(10, 10, "b") } },
        Case("vtoo-wide", 100, 200) { LazyVGrid(columns: [GridItem(.fixed(80)), GridItem(.fixed(60)), GridItem()]) { flex("a").frame(height: 10); box(10, 10, "b"); box(10, 10, "c") } },
        Case("vspacing", 200, 200) { LazyVGrid(columns: [GridItem(spacing: 0), GridItem(spacing: 20), GridItem()], spacing: 3) { ForEach(0 ..< 6) { flex("i\($0)").frame(height: 10) } } },
        Case("vtext", 200, 200) { LazyVGrid(columns: [GridItem(), GridItem()]) { words("alpha", "a"); words("be", "b"); words("a long line of words that must wrap here", "c"); words("d", "d") } },
        Case("h2", 200, 100) { LazyHGrid(rows: [GridItem(), GridItem()]) { ForEach(0 ..< 5) { box(CGFloat(10 + $0 * 3), 10, "i\($0)") } } },
        Case("hadaptive-top", 200, 120) { LazyHGrid(rows: [GridItem(.adaptive(minimum: 30))], alignment: .top, spacing: 5) { ForEach(0 ..< 5) { flex("i\($0)").frame(width: 12) } } },
        Case("vadaptive-narrow", 30, 200) { LazyVGrid(columns: [GridItem(.adaptive(minimum: 40))]) { ForEach(0 ..< 3) { flex("i\($0)").frame(height: 10) } } },
        Case("vnil-min30", nil, nil) { LazyVGrid(columns: [GridItem(.flexible(minimum: 30)), GridItem(.fixed(20))]) { flex("a").frame(height: 10); box(10, 10, "b") } },
        Case("h-tall", 200, 200) { LazyHGrid(rows: [GridItem(.fixed(20)), GridItem(.fixed(20))]) { ForEach(0 ..< 3) { flex("i\($0)").frame(width: 10) } } },
        Case("h-text", 300, 100) { LazyHGrid(rows: [GridItem()]) { words("alpha", "a"); words("be", "b"); box(10, 10, "c") } },
        Case("v-text-box", 200, 200) { LazyVGrid(columns: [GridItem()]) { words("alpha", "a"); box(10, 10, "b"); words("be", "c"); words("d", "d") } },
        Case("span-nil-wide", nil, nil) { Grid { GridRow { box(10, 10, "a"); box(30, 12, "b") }; GridRow { words("a title that spans both columns", "c").gridCellColumns(2) } } },
        Case("fullrow-text-150", 150, nil) { Grid { words("a heading above the rows that wraps in a narrow grid", "h"); GridRow { words("key", "a"); words("value", "b") } } },
        Case("span-flex-300", 300, 100) { Grid { GridRow { box(10, 10, "a"); flex("b"); box(20, 10, "g") }; GridRow { flex("c").gridCellColumns(2); box(6, 6, "f") }; GridRow { flex("d").gridCellColumns(3) } } },
        Case("three-flex-100", 100, 50) { Grid { GridRow { flex("a").frame(minWidth: 10); flex("b").frame(minWidth: 50); flex("c") } } },
    ]
}
