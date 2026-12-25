//
//  CUIDesignLibraryCacheKeyTests.swift
//  SwiftUICoreTests

#if canImport(Darwin) && SWIFTUI_LINK_COREUI

@testable import SwiftUICore
import Testing

@MainActor
struct CUIDesignLibraryCacheKeyTests {
    @Test
    func blendMode() {
        let key = CUIDesignLibraryCacheKey(name: .primary, in: .init(), allowsBlendMode: true)
        let entry = key.fetch()
        #expect(entry.blendMode == .normal)
    }
}
#endif
