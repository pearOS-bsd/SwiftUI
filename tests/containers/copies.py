"""Copies of the pearOS view files that compile against Apple's SwiftUI: our types get an X prefix, and
the few internals they use (the tag trait, navigationTitle) are stubbed or cut.
usage: copies.py <repository> <out-dir>"""
import re, sys

base = sys.argv[1] + '/upstream/SwiftUI/Sources/SwiftUI/View/'
out = sys.argv[2] + '/'
files = ['Navigation/NavigationPath.swift', 'Navigation/NavigationStack.swift', 'Navigation/NavigationLink.swift',
         'Navigation/NavigationSplitView.swift', 'TabView/TabView.swift', 'Table/Table.swift']
types = ('NavigationPath|NavigationStack|NavigationStackContext|NavigationStackContextKey|NavigationViewDestination|'
         'NavigationDestinationModifier|NavigationLink|NavigationSplitView|NavigationSplitViewVisibility|'
         'NavigationColumnWidth|NavigationColumnWidthTraitKey|NavigationColumn|NavigationColumnReader|PlatformSplitView|'
         'TabView|TabViewRoot|TabItemTraitKey|PlatformTabView|Table|TableColumn|TableColumnContent|'
         'TupleTableColumnContent|TableColumnBuilder|TableRowContent|TableForEachContent|PlatformTableView|'
         '_TableColumnDescription|TableColumnCustomization|TableStyle|InsetTableStyle|'
         'BorderedTableStyle|TableStyleOptions|TableStyleKey|_TableStyleOptions|_IdentifiedColumns')
members = ('navigationDestination|navigationSplitViewColumnWidth|tabItem|navigationStackContext|'
           'tableStyle|tableStyleOptions|customizationID')


def rename(source):
    source = re.sub(r'\b(%s)\b' % types, r'X\1', source)
    source = re.sub(r'\.(%s)\b' % members, r'.x\1', source)
    return re.sub(r'\b(func|var) (%s)\b' % members, r'\1 x\2', source)


for name in files:
    source = open(base + name).read().replace('public import SwiftUICore', 'import SwiftUI')
    for marker in ('// MARK: - navigationTitle', '// MARK: - NavigationButtonInput'):
        source = source.split(marker)[0]
    source = re.sub(r'^ *@available\(SwiftUI_.*\n', '', source, flags=re.M)
    source = rename(source).replace('TagValueTraitKey<SelectionValue>', 'XTagKey<SelectionValue>')
    if 'import SwiftUI' not in source:
        source = 'import SwiftUI\n' + source
    open(out + 'X' + name.split('/')[-1], 'w').write(source)

# Apple keeps the tag of .tag() out of reach: the copies take their own, set with .xtag().
cases = open(sys.argv[1] + '/tests/containers/Cases.swift').read()
cases = cases[cases.index('@MainActor func cases()'):].replace('func cases()', 'func xcases()')
cases = rename(cases).replace('.tag(', '.xtag(')
open(out + 'XCases.swift', 'w').write('import SwiftUI\n' + cases)
open(out + 'stubs.swift', 'w').write('''import SwiftUI

struct XTagKey<V: Hashable>: _ViewTraitKey {
    enum Value { case untagged, tagged(V) }
    static var defaultValue: Value { .untagged }
}

// TableRows.swift needs internals of ours: the copy of Table takes rows that are a collection.
public protocol XTableRowContent<TableRowValue> {
    associatedtype TableRowValue: Identifiable
    var _rows: [TableRowValue] { get }
}

public struct XTableForEachContent<Data>: XTableRowContent where Data: RandomAccessCollection, Data.Element: Identifiable {
    var data: Data
    public var _rows: [Data.Element] { Array(data) }
}

struct FixedSidebarTraitKey: _ViewTraitKey {
    static var defaultValue: Bool { false }
}

private struct FixedSidebarKey: EnvironmentKey {
    static var defaultValue: Bool { false }
}

extension EnvironmentValues {
    var isSidebarFixed: Bool {
        get { self[FixedSidebarKey.self] }
        set { self[FixedSidebarKey.self] = newValue }
    }
}

extension View {
    func xtag<V: Hashable>(_ tag: V) -> some View { _trait(XTagKey<V>.self, .tagged(tag)) }
}
''')
