//
//  DebuggerTests.swift
//  SwiftUICoreTests

import SwiftUICore
import Testing

struct DebuggerTests {
    @Test
    func attached() {
        #expect(isDebuggerAttached == false)
    }
}
