//
//  StringHelper.swift
//  SwiftUICompatibilityTests

import Foundation

extension String {
    package var normalizeSwiftUI: String {
        #if SWIFTUI
        self
        #else
        replacingOccurrences(of: "SwiftUI", with: "SwiftUI")
        #endif
    }
}
