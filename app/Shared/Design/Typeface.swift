import CoreText
import SwiftUI

extension Font {
    enum AppWeight: String {
        case medium = "Medium", semibold = "SemiBold", bold = "Bold"
    }

    /// Urbanist, growing with the text size the user chose. Falls back to the system font if the file is missing.
    static func app(_ size: CGFloat, _ weight: AppWeight = .medium, relativeTo style: TextStyle = .body) -> Font {
        _ = registeredFonts
        return .custom("Urbanist-\(weight.rawValue)", size: size.scaled, relativeTo: style)
    }

    /// Registered here once, so neither app needs a list of fonts in its Info.plist.
    private static let registeredFonts: Void = {
        for url in Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: nil) ?? [] {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }()
}
