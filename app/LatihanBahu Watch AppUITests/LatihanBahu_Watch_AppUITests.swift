import XCTest

/// Apple's own accessibility check on the workout screens, and the question about another exercise.
final class LatihanBahuWatchUITests: XCTestCase {
    @MainActor func testSetScreens() throws { try audit("today", "prepare", "counting", "reached", "confirmEnd", "interrupted", "unread", "which", "switched") }
    @MainActor func testResultScreens() throws { try audit("similar", "different", "noReference", "counted", "correct", "delete", "exerciseDone", "allDone") }
    @MainActor func testReferenceScreens() throws { try audit("invite", "recording", "enough", "stop", "broken", "short", "review", "discard", "saved", "replaced", "otherArm") }
    @MainActor func testSetupScreens() throws { try audit("waiting", "wear", "sensor", "denied", "missing", "ready") }

    @MainActor
    private func audit(_ names: String...) throws {
        for name in names {
            let app = XCUIApplication()
            app.launchArguments = ["-sampel", name]
            app.launch()
            XCTAssertLessThan(app.frame.width, 260, "this is not a Watch screen")
            try app.performAccessibilityAudit { issue in
                XCTFail("\(name): \(issue.compactDescription) | \(issue.element?.label ?? "-") \(issue.element?.frame ?? .zero)")
                return true
            }
        }
    }
}
