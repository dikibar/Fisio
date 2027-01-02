import XCTest

/// Apple's own accessibility check on every screen: labels, touch areas, traits and cut-off text.
final class AccessibilityTests: XCTestCase {
    override func setUp() { continueAfterFailure = true }

    @MainActor func testDailyScreens() throws { try audit("today", "emptyToday", "done", "left", "stopped", "history", "emptyHistory", "away", "day") }
    @MainActor func testGuideScreens() throws { try audit("guide", "guideRotation", "guideRow", "guideLeft") }
    @MainActor func testSetScreens() throws { try audit("similar", "different", "counted", "visit", "nothing", "discussed") }
    @MainActor func testReferenceAndPlanScreens() throws { try audit("references", "emptyReferences", "reference", "record", "plan", "edit", "twoArms", "planUpdated") }
    @MainActor func testSettingsScreens() throws { try audit("data", "denied", "about", "wiped", "waiting", "connect", "notPaired", "appMissing", "countFirst") }

    /// The first steps have no sample of their own, because each one needs the answer of the one before.
    @MainActor func testSetupScreens() throws {
        let app = open("welcome")
        try check(app, "welcome")
        app.buttons["Mulai"].tap()
        app.buttons["Angkat depan, Tanpa alat"].tap()
        try check(app, "choose")
        app.buttons["Latihanku tidak ada di sini"].tap()
        XCTAssert(app.buttons["Lanjut"].waitForNonExistence(timeout: 5))
        try check(app, "unsupported")
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["Lanjut"].tap()
        XCTAssert(app.buttons["Simpan"].waitForExistence(timeout: 5))
        try check(app, "target")
        app.buttons["Simpan"].tap()
        XCTAssert(app.buttons["Kirim ke jam"].waitForExistence(timeout: 5))
        try check(app, "summary")
    }

    @MainActor private func audit(_ names: String...) throws {
        for name in names { try check(open(name), name) }
    }

    @MainActor private func open(_ name: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-sampel", name]
        app.launch()
        return app
    }

    /// Contrast is left out: the check reads pixels and refuses ink on white (17.7 to 1). ContrastTests calculates it from the colors.
    /// Dynamic type is left out: the tab bar, the week chart and the system's title bar stop growing on purpose.
    @MainActor private func check(_ app: XCUIApplication, _ name: String) throws {
        try app.performAccessibilityAudit(for: [.elementDetection, .hitRegion, .sufficientElementDescription, .textClipped, .trait]) { issue in
            // Text without an element is part of a picture that VoiceOver skips.
            guard let element = issue.element else { return true }
            XCTFail("\(name): \(issue.compactDescription) | \(element.label) \(element.frame)")
            return true
        }
    }
}
