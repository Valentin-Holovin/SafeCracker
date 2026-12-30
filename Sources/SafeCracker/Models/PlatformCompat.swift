import CoreGraphics
import Foundation
import SceneKit
import SwiftUI

#if os(macOS)
import AppKit

typealias PlatformColor = NSColor
typealias PlatformFont = NSFont
typealias SCNReal = CGFloat

@inline(__always)
func scnVec(_ x: CGFloat, _ y: CGFloat, _ z: CGFloat) -> SCNVector3 {
    SCNVector3(x, y, z)
}

enum PlatformClipboard {
    static func copy(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }
}

#else
import UIKit

typealias PlatformColor = UIColor
typealias PlatformFont = UIFont
typealias SCNReal = Float

@inline(__always)
func scnVec(_ x: CGFloat, _ y: CGFloat, _ z: CGFloat) -> SCNVector3 {
    SCNVector3(Float(x), Float(y), Float(z))
}

enum PlatformClipboard {
    static func copy(_ text: String) {
        UIPasteboard.general.string = text
    }
}
#endif

extension View {
    @ViewBuilder
    func macHover(_ perform: @escaping (Bool) -> Void) -> some View {
        #if os(macOS)
        self.onHover(perform: perform)
        #else
        self
        #endif
    }

    @ViewBuilder
    func platformTooltip(_ text: String) -> some View {
        #if os(macOS)
        self.help(text)
        #else
        self
        #endif
    }
}
