//
//  CoreAnimationPrivateTests.swift
//  SwiftUI_SPITests

import SwiftUI_SPI
import Testing

#if canImport(QuartzCore)
@MainActor
struct CoreAnimationPrivateTests {
    @Test
    func layer() {
        let layer = CALayer()
        #expect(layer.hasBeenCommitted == false)

        #expect(layer.allowsGroupBlending == true)
        layer.allowsGroupBlending = false
        #expect(layer.allowsGroupBlending == false)
        layer.allowsGroupBlending = true
        #expect(layer.allowsGroupBlending == true)

        #expect(layer.swiftUI_viewTestProperties == 0)
        layer.swiftUI_viewTestProperties = 42
        #expect(layer.swiftUI_viewTestProperties == 42)
    }
}
#endif
