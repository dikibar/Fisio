import XCTest

/// Apple's own accessibility check on the workout screens, and the question about another exercise.
final class LatihanBahuWatchUITests: XCTestCase {
    @MainActor func testSetScreens() throws { try audit("today", "prepare", "rotation", "counting", "atTarget", "countingLeft", "countingRotation", "countingRow", "reached", "confirmEnd", "interrupted", "unread", "which", "switched") }
    @MainActor func testResultScreens() throws { try audit("similar", "different", "noReference", "counted", "correct", "delete", "exerciseDone", "allDone") }
    @MainActor func testReferenceScreens() throws { try audit("invite", "recording", "enough", "stop", "broken", "short", "review", "discard", "saved", "replaced", "otherArm") }
    /// The whole screen ends a set when tapped; the button that keeps a recording must stay apart from it.
    @MainActor func testAReferenceCanBeKept() {
        let app = open("enough")
        XCTAssert(app.buttons["Selesai"].waitForExistence(timeout: 5))
        app.buttons["Selesai"].tap()
        XCTAssert(app.buttons["Simpan"].waitForExistence(timeout: 5))
    }

    @MainActor func testSetupScreens() throws { try audit("waiting", "wear", "sensor", "denied", "missing", "ready") }

    @MainActor
    private func audit(_ names: String...) throws {
        for name in names {
            try check(open(name), name)
        }
    }

    /// The guide opens from the screen before a set.
    @MainActor func testGuide() throws {
        for name in ["prepare", "row", "left", "invite"] {
            let app = open(name)
            app.buttons["Cara gerak"].tap()
            let guide = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Lengan lurus'")).firstMatch
            XCTAssert(guide.waitForExistence(timeout: 5))
            guide.tap()      // a still picture is easier to check
            XCUIDevice.shared.rotateDigitalCrown(delta: -5)
            let start = guide.value as? String ?? ""
            XCTAssert(start.hasPrefix(name == "row" ? "35°" : "0°"), start)
            XCUIDevice.shared.rotateDigitalCrown(delta: 0.3)
            XCTAssertNotEqual(guide.value as? String, start)
            let picture = XCTAttachment(screenshot: app.screenshot())
            picture.name = "guide-\(name)"
            picture.lifetime = .keepAlways
            add(picture)
            try check(app, "guide \(name)")
        }
    }

    @MainActor private func open(_ name: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-sampel", name]
        app.launch()
        XCTAssertLessThan(app.frame.width, 260, "this is not a Watch screen")
        return app
    }

    @MainActor private func check(_ app: XCUIApplication, _ name: String) throws {
        try app.performAccessibilityAudit { issue in
            XCTFail("\(name): \(issue.compactDescription) | \(issue.element?.label ?? "-") \(issue.element?.frame ?? .zero)")
            return true
        }
    }
}
