//
//  ViewRendererVendorTests.swift
//  SwiftUICoreTests

import SwiftUICore
import Testing

struct ViewRendererVendorTests {
    @Test
    func cases() {
        #expect(ViewRendererVendor.osui.rawValue == "org.pearos.SwiftUI")
        #expect(ViewRendererVendor.sui.rawValue == "com.apple.SwiftUI")
        #expect(ViewRendererVendor.allCases == [.osui, .sui])
    }

    @Test
    func stringRepresentations() {
        let vendor: ViewRendererVendor = "org.example.Renderer"

        #expect(vendor.rawValue == "org.example.Renderer")
        #expect(vendor.description == "org.example.Renderer")
        #expect("\(ViewRendererVendor.osui)" == "org.pearos.SwiftUI")
    }

    @Test
    func activeVendor() {
        #if SWIFTUI_SWIFTUI_RENDERER
        #expect(viewRendererVendor == .sui)
        #else
        #expect(viewRendererVendor == .osui)
        #endif
    }
}
