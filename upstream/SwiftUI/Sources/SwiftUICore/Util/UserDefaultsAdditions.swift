//
//  UserDefaultsAdditions.swift
//  SwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete

package import Foundation

extension UserDefaults {
    package static let uiKit = UserDefaults(suiteName: "com.apple.UIKit")

    package static let swiftUI = UserDefaults(suiteName: "org.pearos.SwiftUI")
}
