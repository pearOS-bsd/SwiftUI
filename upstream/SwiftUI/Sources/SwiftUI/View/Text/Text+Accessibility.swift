//
//  Text+Accessibility.swift
//  SwiftUI
//
//  Audited for 6.5.4
//  Status: WIP

import Foundation
import SwiftUICore

extension Text {
    enum Accessibility {
        static let comma = Text(
            "comma",
            tableName: "Localizable",
            bundle: .swiftUI
        )

        static let sidebar = Text(
            "sidebar",
            tableName: "Localizable",
            bundle: .swiftUI
        )

        static func drag<S>(_ label: S) -> Text where S: StringProtocol {
            Text("Drag \(String(label))", tableName: "Localizable", bundle: .swiftUI)
        }

        static func drop<S>(_ label: S) -> Text where S: StringProtocol {
            Text("Drop \(String(label))", tableName: "Localizable", bundle: .swiftUI)
        }
    }
}
