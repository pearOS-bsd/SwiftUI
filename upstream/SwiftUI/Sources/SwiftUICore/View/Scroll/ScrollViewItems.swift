//
//  ScrollViewItems.swift
//  SwiftUICore
//
//  Written for pearOS (BSD-2-Clause).
//
//  What a ScrollViewReader needs to find a view by identity: every element of a dynamic container that has an explicit
//  identity (`.id(_:)`, `ForEach`) reports that identity and its frame as a preference.  Only asked for below a scroll
//  view inside a reader.

package import Foundation
package import OpenAttributeGraphShims

package struct ScrollViewItem: Equatable {
    package var id: _ViewList_ID

    /// Frame in the global coordinate space.
    package var frame: CGRect

    /// Whether `id` names this view.  The rows of a container built from subviews (`List`) carry the identity of the
    /// view they were made from inside their own.
    package func isIdentified<ID>(by id: ID) -> Bool where ID: Hashable {
        self.id.containsID(id) || self.id.allExplicitIDs.contains {
            ($0.anyValue as? any HasCustomIDRepresentation)?.containsID(id) == true
        }
    }
}

package struct ScrollViewItemsKey: PreferenceKey {
    package typealias Value = [ScrollViewItem]

    package static let defaultValue: Value = []

    package static func reduce(value: inout Value, nextValue: () -> Value) {
        value.append(contentsOf: nextValue())
    }
}

struct ScrollViewItemTransform: Rule, AsyncAttribute {
    let id: _ViewList_ID
    @Attribute var size: ViewSize
    @Attribute var position: ViewOrigin
    @Attribute var transform: ViewTransform

    var value: (inout [ScrollViewItem]) -> Void {
        var frame = CGRect(origin: .zero, size: size.value)
        frame.convert(to: .global, transform: transform.withPosition(position))
        let item = ScrollViewItem(id: id, frame: frame)
        // The element comes before what it contains, so that the outermost view with an identity is found first.
        return { $0.insert(item, at: 0) }
    }
}
