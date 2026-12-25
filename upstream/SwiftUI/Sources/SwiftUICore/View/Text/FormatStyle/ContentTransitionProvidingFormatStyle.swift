//
//  protocol ContentTransitionProvidingFormatStyle.swift
//  SwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete

package import Foundation

package protocol ContentTransitionProvidingFormatStyle<FormatInput>: FormatStyle {
    func contentTransition<Source>(
        for source: Source
    ) -> ContentTransition where Source: TimeDataSourceStorage, Source.Value == FormatInput
}
