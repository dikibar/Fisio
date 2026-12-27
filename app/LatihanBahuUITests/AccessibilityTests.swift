import XCTest

/// Apple's own accessibility check on every screen: labels, touch areas, contrast, and cut-off text.
final class AccessibilityTests: XCTestCase {
    @MainActor func testSetupScreens() throws { try audit("welcome", "choose", "target", "twoArms", "summary", "connect", "notPaired", "appMissing", "countFirst") }
    @MainActor func testDailyScreens() throws { try audit("today", "emptyToday", "history", "emptyHistory", "away", "day", "similar", "different", "counted", "visit", "nothing", "discussed") }
    @MainActor func testOtherScreens() throws { try audit("references", "emptyReferences", "reference", "record", "plan", "edit", "planUpdated", "data", "denied", "about", "wiped", "waiting") }

    @MainActor
    private func audit(_ names: String...) throws {
        continueAfterFailure = true
        for name in names {
            let app = XCUIApplication()
            app.launchArguments = ["-sampel", name]
            app.launch()
            try app.performAccessibilityAudit { issue in
                XCTFail("\(name): \(issue.compactDescription) | \(issue.element?.label ?? "-") \(issue.element?.frame ?? .zero)")
                return true
            }
        }
    }
}
