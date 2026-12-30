//
//  SearchFieldState.swift
//  SwiftUI
//
//  Audited for 6.5.4
//  Status: Empty

import Foundation
@_spi(ForSwiftUIOnly)
import SwiftUICore

struct SearchFieldState {
    var searchState: SearchState
    var suggestionPlacement: SearchSuggestionsPlacement.Role
    var hasSuggestions: Bool?
    var hasCustomAccessory: Bool?
    var selection: ViewIdentity?
    var text: AttributedString
    var isFocused: Bool
    var focusUpdate: SearchFocusUpdate
}

enum SearchState {
    case searching(Bool)
    case notSearching
}

/// Where search suggestions are shown.
@available(SwiftUI_v4_0, *)
public struct SearchSuggestionsPlacement: Equatable, Sendable {
    enum Role: Sendable {
        case automatic
        case menu
        case content
    }

    var role: Role

    public static var automatic: SearchSuggestionsPlacement { .init(role: .automatic) }
    public static var menu: SearchSuggestionsPlacement { .init(role: .menu) }
    public static var content: SearchSuggestionsPlacement { .init(role: .content) }

    public struct Set: OptionSet, Sendable {
        public typealias Element = Set

        public var rawValue: Int

        public init(rawValue: Int) {
            self.rawValue = rawValue
        }

        public static var menu: Set { Set(rawValue: 1) }
        public static var content: Set { Set(rawValue: 2) }
    }

    public static func == (a: SearchSuggestionsPlacement, b: SearchSuggestionsPlacement) -> Bool {
        a.role == b.role
    }
}

struct SearchFocusUpdate: Equatable {
    var seed: VersionSeed
    var value: Bool

    // 0 is `empty`: the first request has to differ from it
    private static var nextSeed: UInt32 = 1
    static var empty: SearchFocusUpdate = .init(seed: .empty, value: false)

    init(value: Bool) {
        self.seed = VersionSeed(value: Self.nextSeed)
        self.value = value
        Self.nextSeed &+= 1
    }

    private init(seed: VersionSeed, value: Bool) {
        self.seed = seed
        self.value = value
    }

    static func == (lhs: SearchFocusUpdate, rhs: SearchFocusUpdate) -> Bool {
        lhs.seed.matches(rhs.seed)
    }
}
