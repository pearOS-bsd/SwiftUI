//
//  SwiftUIGlueTests.swift
//  SwiftUITests

import Testing
@_spi(ForSwiftUIOnly)
import SwiftUI
@_spi(ForSwiftUIOnly)
import SwiftUICore

// MARK: - SwiftUIGlue

struct SwiftUIGlueTests {
    @Test
    func sharedInstance() {
        #expect(CoreGlue.shared is SwiftUIGlue)
    }
}

// MARK: - SwiftUIGlue2

struct SwiftUIGlue2Tests {
    @Test
    func sharedInstance() {
        #expect(CoreGlue2.shared is SwiftUIGlue2)
    }
}
