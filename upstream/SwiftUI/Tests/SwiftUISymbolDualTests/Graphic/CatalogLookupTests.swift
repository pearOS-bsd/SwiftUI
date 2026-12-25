//
//  CatalogLookupTests.swift
//  SwiftUISymbolDualTests

#if canImport(SwiftUI, _underlyingVersion: 6.0.87)
import Testing
import SwiftUI

extension CatalogAssetMatchType {
    @_silgen_name("SwiftUITestStub_CatalogAssetMatchType_DefaultValue")
    static func defaultValue(swiftUI_idiom: Int) -> [CatalogAssetMatchType]
}

struct CatalogAssetMatchTypeTests {
    @Test(arguments: [8])
    func defaultValue(idiom: Int) {
        let swiftUIValue = CatalogAssetMatchType.defaultValue(idiom: idiom)
        let swiftUIValue = CatalogAssetMatchType.defaultValue(swiftUI_idiom: idiom)
        print("Open: \(swiftUIValue) SwiftUI: \(swiftUIValue)")
        #expect(swiftUIValue == swiftUIValue)
    }
}

#endif
