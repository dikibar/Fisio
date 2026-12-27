import SwiftUI
import Testing
@testable import LatihanBahu

/// Every text color on every background it is used on. 4.5 to 1 is the limit for normal text in WCAG 2.
struct ContrastTests {
    @Test(arguments: [(Color.ink, "ink"), (.inkSoft, "inkSoft"), (.danger, "danger")], [Color.white, .backdrop, .quiet, .notice])
    func textIsReadable(_ text: (color: Color, name: String), on background: Color) {
        #expect(contrast(text.color, background) >= 4.5, "\(text.name)")
    }

    @Test(arguments: [Color.ink, .action, .danger])
    func whiteTextIsReadable(on background: Color) { #expect(contrast(.white, background) >= 4.5) }

    private func contrast(_ a: Color, _ b: Color) -> Double {
        let light = [a, b].map { color in
            let c = color.resolve(in: EnvironmentValues())
            return 0.2126 * Double(c.linearRed) + 0.7152 * Double(c.linearGreen) + 0.0722 * Double(c.linearBlue)
        }.sorted()
        return (light[1] + 0.05) / (light[0] + 0.05)
    }
}
