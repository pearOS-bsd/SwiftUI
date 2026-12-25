//
//  CoreSystemUtils.swift
//  SwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete

import CoreFoundation_Private
package import SwiftUI_SPI

// NOTE: use runtime check instead of #if targetEnvironment(macCatalyst)
// Because Mac Catalyst will use macOS-varient build of SwiftUICore.framework and Mac Catalyst/UIKitForMac varient of SwiftUI.framework
@inline(__always)
package func isCatalyst() -> Bool {
    #if os(macOS) || targetEnvironment(macCatalyst)
    _CFMZEnabled()
    #else
    false
    #endif
}

@inline(__always)
package func isUIKitBased() -> Bool {
    #if os(macOS) || targetEnvironment(macCatalyst)
    _CFMZEnabled()
    #elseif os(iOS) || os(visionOS)
    true
    #else
    false
    #endif
}

@inline(__always)
package func isAppKitBased() -> Bool {
    #if os(macOS) || targetEnvironment(macCatalyst)
    !_CFMZEnabled()
    #else
    false
    #endif
}

extension CoreSystem {
    @inline(__always)
    package static var `default`: CoreSystem {
        #if canImport(Darwin)
        isAppKitBased() ? .appKit : .uiKit
        #else
        .unknown
        #endif
    }
}

extension ViewSystem {
    @inline(__always)
    package static var `default`: ViewSystem {
        #if canImport(Darwin)
        isAppKitBased() ? .nsView : .uiView
        #else
        .caLayer
        #endif
    }
}
