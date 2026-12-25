//
//  Export.swift
//  SwiftUICompatibilityTests

#if SWIFTUI
@_exported import OpenObservation
@_exported import SwiftUI
let compatibilityTestEnabled = false
#else
@_exported import Observation
@_exported import SwiftUI
let compatibilityTestEnabled = true
#endif

#if SWIFTUI_OPENCOMBINE
@_exported import OpenCombine
#else
@_exported import Combine
#endif
