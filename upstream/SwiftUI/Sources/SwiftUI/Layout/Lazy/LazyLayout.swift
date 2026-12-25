//
//  LazyLayout.swift
//  SwiftUI
//
//  Audited for 6.5.4
//  Status: WIP

@_spi(ForSwiftUIOnly)
import SwiftUICore

// MARK: - _LazyLayout_PlacedSubview

struct _LazyLayout_PlacedSubview {
    var item: LazyLayoutCacheItem
    var placement: _Placement
    var index: Int
}

// MARK: - LazyLayoutCacheItem [TBA]

class LazyLayoutCacheItem {
    // TODO: Add the cache item storage and lifecycle.
    var id: _ViewList_ID {
        get { _swiftUIUnimplementedFailure() }
        set { _swiftUIUnimplementedFailure() }
    }

    var section: LazyLayoutCacheSection {
        get { _swiftUIUnimplementedFailure() }
        set { _swiftUIUnimplementedFailure() }
    }
}

// MARK: - LazyLayoutCacheSection

struct LazyLayoutCacheSection {
    var id: UInt32?
    var isHeader: Bool
    var isFooter: Bool
}
