//
//  AccessibilityTextLayoutProperties.swift
//  SwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

@_spi(Private)
import SwiftUICore

// MARK: - AccessibilityTextLayoutProperties

enum AccessibilityTextLayoutProperties {
    case custom(TextLayoutProperties)
    case automatic
}
