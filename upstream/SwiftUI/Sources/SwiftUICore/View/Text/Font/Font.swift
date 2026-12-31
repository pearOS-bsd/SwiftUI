//
//  Font.swift
//  SwiftUICore
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: 3D5D82E35921924EBCD40D1BFB222CC3 (SwiftUICore)

public import Foundation
#if canImport(CoreText)
public import CoreText
#endif

// MARK: - Font

/// An environment-dependent font.
///
/// The system resolves a font's value at the time it uses the font in a given
/// environment because ``Font`` is a late-binding token.
@available(SwiftUI_v1_0, *)
@frozen
public struct Font: Hashable, Sendable {
    private var provider: AnyFontBox

    func resolve(in context: Context) -> CTFontDescriptor {
        provider.resolve(in: context)
    }

    func resolveTraits(in enviroment: EnvironmentValues) -> ResolvedTraits {
        let context = enviroment.fontResolutionContext
        var traits = provider.resolveTraits(in: context)
        for modifier in enviroment.fontModifiers {
            modifier.modify(traits: &traits)
        }
        return traits
    }

    init(box: AnyFontBox) {
        self.provider = box
    }

    init<P>(provider: P) where P: FontProvider {
        self.init(box: FontBox(base: provider))
    }

    @_spi(Private)
    public struct ResolvedTraits {
        var pointSize: CGFloat
        var weight: CGFloat
        var width: CGFloat?

        public init(pointSize: CGFloat, weight: CGFloat) {
            self.pointSize = pointSize
            self.weight = weight
            self.width = nil
        }

        public init(_ descriptor: CTFontDescriptor) {
            #if canImport(CoreText)
            if let sizeValue = CTFontDescriptorCopyAttribute(descriptor, kCTFontSizeAttribute),
               let size = sizeValue as? CGFloat {
                self.pointSize = size
            } else {
                self.pointSize = 0.0
            }
            self.weight = CTFontDescriptorGetWeight(descriptor)
            self.width = nil
            #else
            _swiftUIPlatformUnimplementedFailure()
            #endif
        }

        public init(
            textStyle: Font.TextStyle,
            weight: Font.Weight?,
            dynamicTypeSize: DynamicTypeSize
        ) {
            #if canImport(CoreText)
            var w: CGFloat = 0.0
            let size = CTFontDescriptorGetTextStyleSize(
                textStyle.ctTextStyle,
                dynamicTypeSize.ctTextSize,
                -1,
                &w,
                nil
            )
            self.pointSize = size
            self.weight = weight?.value ?? w
            self.width = nil
            #else
            _swiftUIPlatformUnimplementedFailure()
            #endif
        }

        public init(
            textStyle: Font.TextStyle,
            weight: Font.Weight?,
            sizeCategory: ContentSizeCategory
        ) {
            self.init(
                textStyle: textStyle,
                weight: weight,
                dynamicTypeSize: .init(sizeCategory)
            )
        }

        public init(
            textStyle: Font.PrivateTextStyle,
            weight: Font.Weight?,
            dynamicTypeSize: DynamicTypeSize
        ) {
            #if canImport(CoreText)
            var w: CGFloat = 0.0
            let size = CTFontDescriptorGetTextStyleSize(
                textStyle.value,
                dynamicTypeSize.ctTextSize,
                -1,
                &w,
                nil
            )
            self.pointSize = size
            self.weight = weight?.value ?? w
            self.width = nil
            #else
            _swiftUIPlatformUnimplementedFailure()
            #endif
        }
    }

    public func hash(into hasher: inout Hasher) {
        provider.hasher(into: &hasher)
    }

    public static func == (lhs: Font, rhs: Font) -> Bool {
        lhs.provider.isEqual(to: rhs.provider)
    }
}

@_spi(Private)
extension Font {
    public func resolveTraits(in context: Font.Context) -> Font.ResolvedTraits {
        provider.resolveTraits(in: context)
    }
}

@_spi(Private)
@available(*, unavailable)
extension Font.ResolvedTraits: Sendable {}

// MARK: - FontProvider

protocol FontProvider: Hashable {
    func resolve(in context: Font.Context) -> CTFontDescriptor
    func resolveTraits(in context: Font.Context) -> Font.ResolvedTraits
}

extension FontProvider {
    func resolveTraits(in context: Font.Context) -> Font.ResolvedTraits {
        .init(resolve(in: context))
    }
}

// MARK: - FontBox

@usableFromInline
class AnyFontBox: @unchecked Sendable {
    func resolve(in context: Font.Context) -> CTFontDescriptor {
        _swiftUIBaseClassAbstractMethod()
    }

    func resolveTraits(in context: Font.Context) -> Font.ResolvedTraits {
        _swiftUIBaseClassAbstractMethod()
    }

    func isEqual(to other: AnyFontBox) -> Bool {
        _swiftUIBaseClassAbstractMethod()
    }

    func hasher(into hasher: inout Hasher) {
        _swiftUIBaseClassAbstractMethod()
    }
}

private class FontBox<Base>: AnyFontBox, @unchecked Sendable where Base: FontProvider {
    let base: Base

    init(base: Base) {
        self.base = base
    }

    override func resolve(in context: Font.Context) -> CTFontDescriptor {
        base.resolve(in: context)
    }

    override func resolveTraits(in context: Font.Context) -> Font.ResolvedTraits {
        base.resolveTraits(in: context)
    }

    override func isEqual(to other: AnyFontBox) -> Bool {
        guard let other = other as? FontBox<Base> else {
            return false
        }
        return base == other.base
    }

    override func hasher(into hasher: inout Hasher) {
        base.hash(into: &hasher)
    }
}

// MARK: - Font.Context

extension Font {
    @_spi(Private)
    @available(SwiftUI_v3_0, *)
    public struct Context: Hashable {
        @available(SwiftUI_v4_0, *)
        public var sizeCategory: ContentSizeCategory

        @available(SwiftUI_v4_0, *)
        public var legibilityWeight: LegibilityWeight?

        @available(SwiftUI_v6_0, *)
        public var fontDefinition: FontDefinitionType

        @available(SwiftUI_v6_0, *)
        public var watchDisplayVariant: WatchDisplayVariant

        @available(SwiftUI_v6_0, *)
        public var shouldRedactContent: Bool
    }

    @_spi(Private)
    public func platformFont(
        in context: Font.Context
    ) -> CTFont {
        Self.fontCache[ResolvedKey(
            font: self,
            modifiers: [],
            context: context
        )]
    }

    package func platformFont(
        in context: Font.Context,
        modifiers: [AnyFontModifier]
    ) -> CTFont {
        Self.fontCache[ResolvedKey(
            font: self,
            modifiers: modifiers,
            context: context
        )]
    }

    package func platformFont(
        in environment: EnvironmentValues,
        modifiers: [AnyFontModifier]
    ) -> CTFont {
        Self.fontCache[ResolvedKey(
            font: self,
            modifiers: modifiers,
            context: environment.fontResolutionContext
        )]
    }

    package func platformFont(
        in environment: EnvironmentValues
    ) -> CTFont {
        Self.fontCache[ResolvedKey(
            font: self,
            modifiers: environment.fontModifiers,
            context: environment.fontResolutionContext
        )]
    }

    package static func scaleFactor(
        textStyle: Font.TextStyle,
        in category: DynamicTypeSize
    ) -> CGFloat {
        #if canImport(CoreText)
        let key = RatioKey(textStyle: textStyle, category: category)
        if let value = Self.ratioCache[key] {
            return value
        } else {
            var s1 = CGFloat.zero
            var s2 = CGFloat.zero
            _ = CTFontDescriptorGetTextStyleSize(
                textStyle.ctTextStyle,
                category.ctTextSize,
                -1,
                nil,
                &s1
            )
            _ = CTFontDescriptorGetTextStyleSize(
                textStyle.ctTextStyle,
                CoreGlue2.shared.systemDefaultDynamicTypeSize.ctTextSize,
                -1,
                nil,
                &s2
            )
            let ratio = s1 / s2
            Self.ratioCache[key] = ratio
            return ratio
        }
        #else
        _swiftUIPlatformUnimplementedFailure()
        #endif
    }
}

@_spi(Private)
@available(*, unavailable)
extension Font.Context: Sendable {}

// MARK: - Font.Context + CustomDebugStringConvertible

@_spi(Private)
extension Font.Context: CustomDebugStringConvertible {
    public var debugDescription: String {
        #if os(watchOS)
        let watchDisplayVariantDescription = String(describing: watchDisplayVariant)
        #else
        let watchDisplayVariantDescription = "-"
        #endif
        return #"""
        Font.Context(
            sizeCategory: \#(sizeCategory)
            legibilityWeight: \#(legibilityWeight.debugDescription)
            fontDefinition: \#(fontDefinition)
            watchDisplayVariant: \#(watchDisplayVariantDescription)
            shouldRedactContent: \#(shouldRedactContent ? "true" : "false")
        )
        """#
    }
}

// MARK: - EnvironmentValues + Font.Context

@_spi(Private)
@available(SwiftUI_v4_0, *)
extension EnvironmentValues {
    private struct FontContextKey: DerivedEnvironmentKey {
        static func value(in environment: EnvironmentValues) -> Font.Context {
            Font.Context(
                sizeCategory: environment.sizeCategory, 
                legibilityWeight: environment.legibilityWeight,
                fontDefinition: environment.fontDefinition,
                watchDisplayVariant: environment.watchDisplayVariant,
                shouldRedactContent: environment.shouldRedactContent
            )
        }
    }

    public var fontResolutionContext: Font.Context {
        self[FontContextKey.self]
    }
}

extension Font {
    private struct ResolvedKey: Hashable {
        var font: Font
        var modifiers: [AnyFontModifier]
        var context: Font.Context
    }

    private struct RatioKey: Hashable {
        var textStyle: Font.TextStyle
        var category: DynamicTypeSize
    }

    private static var fontCache: ObjectCache<ResolvedKey, CTFont> = {
        let cache: ObjectCache<ResolvedKey, CTFont> = ObjectCache { resolved in
            #if canImport(CoreText)
            let context = resolved.context
            var descriptor = resolved.font.resolve(in: context)
            for modifier in resolved.modifiers {
                modifier.modify(descriptor: &descriptor, in: context)
            }
            return CTFontCreateWithFontDescriptor(
                descriptor,
                0.0,
                nil
            )
            #else
            _swiftUIPlatformUnimplementedFailure()
            #endif
        }
        return cache
    }()

    private static var ratioCache: [RatioKey: CGFloat] = [:]
}

// MARK: - Font.Resolved

#if canImport(CoreText)
@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
extension Font {
    /// The font an environment gives for a `Font`.
    public struct Resolved {
        public var ctFont: CTFont

        package init(ctFont: CTFont) {
            self.ctFont = ctFont
        }
    }

    /// The font of text that asks for none.
    public static var `default`: Font { .body }

    public func resolve(in environment: EnvironmentValues) -> Font.Resolved {
        Resolved(ctFont: platformFont(in: environment))
    }
}
#endif
