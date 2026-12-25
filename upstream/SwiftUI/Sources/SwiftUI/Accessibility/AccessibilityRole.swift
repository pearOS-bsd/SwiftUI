//
//  AccessibilityRole.swift
//  SwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

import libAccessibilityPrivate
import SwiftUI_SPI

// MARK: - AccessibilityRole

struct AccessibilityRole {
    var resolved: Resolved

    #if !canImport(Darwin)
    struct Resolved {
        var traits: AXSwiftUITraits
        var automationType: AXAutomationType?
    }
    #endif
}
