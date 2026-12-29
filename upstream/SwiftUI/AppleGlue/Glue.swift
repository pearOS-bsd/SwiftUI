// The glue object that Apple's SwiftUICore asks SwiftUI.framework for.  AppKit links Apple's SwiftUICore and draws
// parts of its own user interface with it (NSAlert on macOS 26); that core dlopens SwiftUI.framework (ours) and
// casts the object to its own CoreGlue2, so this one class has to be a subclass of Apple's, not of ours.
import AppleCoreGlue
import Foundation

@objc(PearAppleCoreGlue2)
final class PearAppleCoreGlue2: CoreGlue2 {
    override func transformingEquivalentAttributes(_ attributedString: AttributedString) -> AttributedString {
        attributedString
    }
}

// A class with a resilient superclass is made at run time: ask for it through a function, not by name.
@_cdecl("PearAppleCoreGlue2Class")
public func pearAppleCoreGlue2Class() -> AnyObject {
    PearAppleCoreGlue2.self as AnyObject
}
