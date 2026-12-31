//
//  Solarium.swift
//  SwiftUICore
//
//  Written for pearOS (BSD-2-Clause).  Whether the design of macOS 26 is in use, as AppKit and DesignLibrary ask
//  SwiftUICore.  The case names and their order, and the meaning of the levels, are those of macOS 26.7.2
//  (docs/SWIFTUICORE.md).

public import Foundation

/// The design of macOS 26.
@available(SwiftUI_v6_0, *)
public struct Solarium {
    public enum EnablementIdiom: Hashable {
        case iOS
        case macOS
        case tvOS
        case watchOS

        /// The idiom a view's interface idiom belongs to.  Anything that is not a Mac, a television or a watch is
        /// counted with the phone.
                public init(_ idiom: AnyInterfaceIdiom) {
            if idiom.accepts(MacInterfaceIdiom.self) || idiom.accepts(MacCatalystInterfaceIdiom.self) {
                self = .macOS
            } else if idiom.accepts(TVInterfaceIdiom.self) {
                self = .tvOS
            } else if idiom.accepts(WatchInterfaceIdiom.self) {
                self = .watchOS
            } else {
                self = .iOS
            }
        }
    }

    public enum EnablementLevel: Hashable {
        case disabled
        /// The design is present, but the program was made for the one before it.
        case compatibility
        case enabled
    }

    public init() {}

    /// Apple turns the design off with a feature flag; pearOS with a preference.  A program built before macOS 26, or
    /// one whose Info.plist says `UIDesignRequiresCompatibility`, keeps the earlier design.
    public static func enablement(_ idiom: EnablementIdiom) -> EnablementLevel {
        if UserDefaults.standard.bool(forKey: "com.apple.SwiftUI.DisableSolarium") {
            return .disabled
        }
        if isLinkedOnOrAfter(.v7), Bundle.main.object(forInfoDictionaryKey: "UIDesignRequiresCompatibility") as? Bool != true {
            return .enabled
        }
        return .compatibility
    }

    public static func isEnabled(_ idiom: EnablementIdiom) -> Bool {
        enablement(idiom) == .enabled
    }

        public static func isEnabled(for idiom: AnyInterfaceIdiom) -> Bool {
        isEnabled(EnablementIdiom(idiom))
    }

    public static func useMetrics(for idiom: EnablementIdiom) -> Bool {
        enablement(idiom) == .enabled
    }

    public static func evaluate(inputs: _GraphInputs) -> Bool {
        isEnabled(for: inputs.interfaceIdiom)
    }

    public static func evaluate(listInputs: _ViewListInputs) -> Bool {
        evaluate(inputs: listInputs.base)
    }
}

@available(SwiftUI_v6_0, *)
extension Solarium: ViewInputPredicate {}
