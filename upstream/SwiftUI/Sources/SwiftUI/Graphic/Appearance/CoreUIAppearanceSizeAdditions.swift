//
//  CoreUIAppearanceSizeAdditions.swift
//  SwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

#if os(macOS) && SWIFTUI_LINK_COREUI
import CoreUI
import SwiftUICore

extension ControlSize {
    var coreUIControlSize: CFString {
        switch self {
        case .mini:
            kCUISizeMini
        case .small:
            kCUISizeSmall
        case .regular:
            kCUISizeRegular
        case .large, .extraLarge:
            kCUISizeLarge
        }
    }
}
#endif
