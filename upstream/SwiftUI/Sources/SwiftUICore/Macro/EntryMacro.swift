//
//  EntryMacro.swift
//  SwiftUICore

@attached(accessor) @attached(peer, names: prefixed(__Key_)) public macro Entry() = #externalMacro(
    module: "SwiftUIMacros", type: "EntryMacro"
)

@attached(accessor) public macro __EntryDefaultValue() = #externalMacro(
    module: "SwiftUIMacros", type: "EntryDefaultValueMacro"
)
