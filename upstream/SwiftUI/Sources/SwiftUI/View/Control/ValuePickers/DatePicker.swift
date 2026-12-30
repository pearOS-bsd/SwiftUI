//
//  DatePicker.swift
//  SwiftUI
//
//  Written for pearOS from Apple's declarations: a label and an NSDatePicker.

public import Foundation
public import SwiftUICore
#if os(macOS)
import AppKit
#endif

public struct DatePickerComponents: OptionSet, Sendable {
    public let rawValue: UInt

    public init(rawValue: UInt) {
        self.rawValue = rawValue
    }

    // UIDatePicker.Mode's order, as Apple's raw values are not observable by programs that use the names.
    public static let hourAndMinute = DatePickerComponents(rawValue: 1 << 0)
    public static let date = DatePickerComponents(rawValue: 1 << 1)
    public static let hourMinuteAndSecond = DatePickerComponents(rawValue: 1 << 2)
}

public struct DatePickerStyleConfiguration {
    @MainActor
    @preconcurrency
    public struct Label: ViewAlias {
        nonisolated init() {
            _swiftUIEmptyStub()
        }
    }

    public let label: Label

    @Binding public var selection: Date

    public var minimumDate: Date?

    public var maximumDate: Date?

    public var displayedComponents: DatePickerComponents
}

@available(*, unavailable)
extension DatePickerStyleConfiguration: Sendable {}

@available(*, unavailable)
extension DatePickerStyleConfiguration.Label: Sendable {}

@MainActor
@preconcurrency
public protocol DatePickerStyle {
    associatedtype Body: View

    @ViewBuilder
    func makeBody(configuration: Configuration) -> Body

    typealias Configuration = DatePickerStyleConfiguration
}

/// The AppKit appearance of a date picker.
enum DatePickerAppearance {
    case stepperField, field, graphical
}

struct AppKitDatePickerBody: View {
    var configuration: DatePickerStyleConfiguration
    var appearance: DatePickerAppearance

    var body: some View {
        LabeledContent {
            #if os(macOS)
            AppKitDatePicker(
                selection: configuration.$selection,
                minimumDate: configuration.minimumDate,
                maximumDate: configuration.maximumDate,
                components: configuration.displayedComponents,
                appearance: appearance
            )
            .fixedSize()
            #endif
        } label: {
            configuration.label
        }
    }
}

public struct DefaultDatePickerStyle: DatePickerStyle {
    nonisolated public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        AppKitDatePickerBody(configuration: configuration, appearance: .stepperField)
    }
}

public struct CompactDatePickerStyle: DatePickerStyle {
    nonisolated public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        AppKitDatePickerBody(configuration: configuration, appearance: .field)
    }
}

public struct StepperFieldDatePickerStyle: DatePickerStyle {
    nonisolated public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        AppKitDatePickerBody(configuration: configuration, appearance: .stepperField)
    }
}

public struct FieldDatePickerStyle: DatePickerStyle {
    nonisolated public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        AppKitDatePickerBody(configuration: configuration, appearance: .field)
    }
}

public struct GraphicalDatePickerStyle: DatePickerStyle {
    nonisolated public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        AppKitDatePickerBody(configuration: configuration, appearance: .graphical)
    }
}

extension DatePickerStyle where Self == DefaultDatePickerStyle {
    public static var automatic: DefaultDatePickerStyle { .init() }
}

extension DatePickerStyle where Self == CompactDatePickerStyle {
    public static var compact: CompactDatePickerStyle { .init() }
}

extension DatePickerStyle where Self == StepperFieldDatePickerStyle {
    public static var stepperField: StepperFieldDatePickerStyle { .init() }
}

extension DatePickerStyle where Self == FieldDatePickerStyle {
    public static var field: FieldDatePickerStyle { .init() }
}

extension DatePickerStyle where Self == GraphicalDatePickerStyle {
    public static var graphical: GraphicalDatePickerStyle { .init() }
}

private struct DatePickerStyleKey: EnvironmentKey {
    static var defaultValue: (@MainActor (DatePickerStyleConfiguration) -> AnyView)? { nil }
}

extension View {
    nonisolated public func datePickerStyle<S>(_ style: S) -> some View where S: DatePickerStyle {
        transformEnvironment(\.self) { environment in
            nonisolated(unsafe) let style = style
            environment[DatePickerStyleKey.self] = { configuration in
                AnyView(style.makeBody(configuration: configuration))
            }
        }
    }
}

private struct ResolvedDatePicker: View {
    var configuration: DatePickerStyleConfiguration
    @Environment(\.self) private var environment

    var body: some View {
        if let style = environment[DatePickerStyleKey.self] {
            style(configuration)
        } else {
            AnyView(AppKitDatePickerBody(configuration: configuration, appearance: .stepperField))
        }
    }
}

/// A control for selecting an absolute date.
public struct DatePicker<Label>: View where Label: View {
    public typealias Components = DatePickerComponents

    var label: Label
    var selection: Binding<Date>
    var minimumDate: Date?
    var maximumDate: Date?
    var displayedComponents: DatePickerComponents

    nonisolated init(selection: Binding<Date>, minimumDate: Date?, maximumDate: Date?, displayedComponents: Components, label: Label) {
        self.label = label
        self.selection = selection
        self.minimumDate = minimumDate
        self.maximumDate = maximumDate
        self.displayedComponents = displayedComponents
    }

    @MainActor
    @preconcurrency
    public var body: some View {
        ResolvedDatePicker(
            configuration: DatePickerStyleConfiguration(
                label: .init(),
                selection: selection,
                minimumDate: minimumDate,
                maximumDate: maximumDate,
                displayedComponents: displayedComponents
            )
        )
        .viewAlias(DatePickerStyleConfiguration.Label.self) {
            label
        }
    }
}

@available(*, unavailable)
extension DatePicker: Sendable {}

extension DatePicker {
    nonisolated public init(selection: Binding<Date>, displayedComponents: Components = [.hourAndMinute, .date], @ViewBuilder label: () -> Label) {
        self.init(selection: selection, minimumDate: nil, maximumDate: nil, displayedComponents: displayedComponents, label: label())
    }

    nonisolated public init(selection: Binding<Date>, in range: ClosedRange<Date>, displayedComponents: Components = [.hourAndMinute, .date], @ViewBuilder label: () -> Label) {
        self.init(selection: selection, minimumDate: range.lowerBound, maximumDate: range.upperBound, displayedComponents: displayedComponents, label: label())
    }

    nonisolated public init(selection: Binding<Date>, in range: PartialRangeFrom<Date>, displayedComponents: Components = [.hourAndMinute, .date], @ViewBuilder label: () -> Label) {
        self.init(selection: selection, minimumDate: range.lowerBound, maximumDate: nil, displayedComponents: displayedComponents, label: label())
    }

    nonisolated public init(selection: Binding<Date>, in range: PartialRangeThrough<Date>, displayedComponents: Components = [.hourAndMinute, .date], @ViewBuilder label: () -> Label) {
        self.init(selection: selection, minimumDate: nil, maximumDate: range.upperBound, displayedComponents: displayedComponents, label: label())
    }
}

extension DatePicker where Label == Text {
    nonisolated public init(_ titleKey: LocalizedStringKey, selection: Binding<Date>, displayedComponents: Components = [.hourAndMinute, .date]) {
        self.init(selection: selection, displayedComponents: displayedComponents) { Text(titleKey) }
    }

    nonisolated public init(_ titleKey: LocalizedStringKey, selection: Binding<Date>, in range: ClosedRange<Date>, displayedComponents: Components = [.hourAndMinute, .date]) {
        self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(titleKey) }
    }

    nonisolated public init(_ titleKey: LocalizedStringKey, selection: Binding<Date>, in range: PartialRangeFrom<Date>, displayedComponents: Components = [.hourAndMinute, .date]) {
        self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(titleKey) }
    }

    nonisolated public init(_ titleKey: LocalizedStringKey, selection: Binding<Date>, in range: PartialRangeThrough<Date>, displayedComponents: Components = [.hourAndMinute, .date]) {
        self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(titleKey) }
    }

    @_disfavoredOverload
    nonisolated public init<S>(_ title: S, selection: Binding<Date>, displayedComponents: Components = [.hourAndMinute, .date]) where S: StringProtocol {
        self.init(selection: selection, displayedComponents: displayedComponents) { Text(title) }
    }

    @_disfavoredOverload
    nonisolated public init<S>(_ title: S, selection: Binding<Date>, in range: ClosedRange<Date>, displayedComponents: Components = [.hourAndMinute, .date]) where S: StringProtocol {
        self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(title) }
    }

    @_disfavoredOverload
    nonisolated public init<S>(_ title: S, selection: Binding<Date>, in range: PartialRangeFrom<Date>, displayedComponents: Components = [.hourAndMinute, .date]) where S: StringProtocol {
        self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(title) }
    }

    @_disfavoredOverload
    nonisolated public init<S>(_ title: S, selection: Binding<Date>, in range: PartialRangeThrough<Date>, displayedComponents: Components = [.hourAndMinute, .date]) where S: StringProtocol {
        self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(title) }
    }
}

#if os(macOS)
private struct AppKitDatePicker: NSViewRepresentable {
    var selection: Binding<Date>
    var minimumDate: Date?
    var maximumDate: Date?
    var components: DatePickerComponents
    var appearance: DatePickerAppearance

    final class Coordinator: NSObject {
        var selection: Binding<Date>?

        @MainActor
        @objc func changed(_ sender: NSDatePicker) {
            selection?.wrappedValue = sender.dateValue
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> NSDatePicker {
        let picker = NSDatePicker()
        picker.target = context.coordinator
        picker.action = #selector(Coordinator.changed(_:))
        return picker
    }

    func updateNSView(_ picker: NSDatePicker, context: Context) {
        context.coordinator.selection = selection
        switch appearance {
        case .stepperField: picker.datePickerStyle = .textFieldAndStepper
        case .field: picker.datePickerStyle = .textField
        case .graphical: picker.datePickerStyle = .clockAndCalendar
        }
        var elements: NSDatePicker.ElementFlags = []
        if components.contains(.date) { elements.insert(.yearMonthDay) }
        if components.contains(.hourMinuteAndSecond) { elements.insert(.hourMinuteSecond) }
        else if components.contains(.hourAndMinute) { elements.insert(.hourMinute) }
        picker.datePickerElements = elements
        picker.minDate = minimumDate
        picker.maxDate = maximumDate
        picker.locale = context.environment.locale
        picker.calendar = context.environment.calendar
        picker.timeZone = context.environment.timeZone
        picker.isEnabled = context.environment.isEnabled
        if picker.dateValue != selection.wrappedValue {
            picker.dateValue = selection.wrappedValue
        }
    }
}
#endif
