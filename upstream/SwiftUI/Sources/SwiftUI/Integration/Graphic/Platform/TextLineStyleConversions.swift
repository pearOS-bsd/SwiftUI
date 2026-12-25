//
//  TextLineStyleConversions.swift
//  SwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

#if canImport(UIFoundation_Private) && !SWIFTUI_XCFRAMEWORK_BUILD
public import UIFoundation_Private

@available(SwiftUI_v3_0, *)
extension Text.LineStyle {

    /// Creates a ``Text.LineStyle`` from ``NSUnderlineStyle``.
    ///
    /// > Note: Use this initializer only if you need to convert an existing
    /// ``NSUnderlineStyle`` to a SwiftUI ``Text.LineStyle``.
    /// Otherwise, create a ``Text.LineStyle`` using an
    /// initializer like ``init(pattern:color:)``.
    ///
    /// - Parameter nsUnderlineStyle: A value of ``NSUnderlineStyle``
    /// to wrap with ``Text.LineStyle``.
    ///
    /// - Returns: A new ``Text.LineStyle`` or `nil` when
    /// `nsUnderlineStyle` contains styles not supported by ``Text.LineStyle``.
    public init?(nsUnderlineStyle: NSUnderlineStyle) {
        self.init(_nsUnderlineStyle: nsUnderlineStyle)
    }
}

@available(SwiftUI_v3_0, *)
extension NSUnderlineStyle {

    /// Creates a ``NSUnderlineStyle`` from ``Text.LineStyle``.
    ///
    /// - Parameter lineStyle: A value of ``Text.LineStyle``
    /// to wrap with ``NSUnderlineStyle``.
    ///
    /// - Returns: A new ``NSUnderlineStyle``.
    public init(_ lineStyle: Text.LineStyle) {
        self = lineStyle.nsUnderlineStyle
    }
}
#endif
