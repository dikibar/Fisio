import XCTest

final class LatihanBahuUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    /// Choose, set targets, check, send. Uses sample content, so nothing stored on the simulator changes.
    @MainActor
    func testSetupKeepsWhatTheUserChose() {
        let app = open("welcome")
        app.buttons["Mulai"].tap()
        app.buttons["Angkat depan, Tanpa alat"].tap()
        app.buttons["Rotasi luar, Pita elastis"].tap()
        app.buttons["Lanjut"].tap()
        app.buttons["Cara gerak Angkat depan"].tap()
        XCTAssert(app.buttons["Jeda"].waitForExistence(timeout: 5))
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssert(app.buttons["Lengan kiri"].waitForExistence(timeout: 5))
        app.buttons["Lengan kiri"].tap()
        app.buttons["Simpan"].tap()
        XCTAssert(app.buttons["Ubah Angkat depan"].waitForExistence(timeout: 5))
        XCTAssert(app.buttons["Ubah Rotasi luar"].exists)
        XCTAssertEqual(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Kanan dan kiri'")).count, 2)

        app.buttons["Ubah Rotasi luar"].tap()
        app.buttons["Lengan kiri"].tap()
        app.buttons["Simpan"].tap()
        XCTAssert(app.buttons["Kirim ke jam"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Kanan dan kiri'")).count, 1)

        app.buttons["Kirim ke jam"].tap()
        app.buttons["Nanti saja"].tap()
        XCTAssert(app.staticTexts["Belum dimulai"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testCorrectDeleteAndDiscussASet() {
        let app = open("different")
        app.buttons["Koreksi jumlah"].tap()
        app.buttons["Kurangi"].tap()
        app.buttons["Simpan"].tap()
        XCTAssert(app.staticTexts["Dikoreksi. Jam menghitung 12."].waitForExistence(timeout: 5))
        app.buttons["Hapus set"].tap()
        let confirm = app.scrollViews.buttons["Hapus set"]
        XCTAssert(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        XCTAssert(app.buttons["Koreksi jumlah"].waitForNonExistence(timeout: 5))
    }

    @MainActor
    func testDiscussedSetsCanComeBack() {
        let app = open("visit")
        app.buttons["Tandai sudah dibahas"].tap()
        app.buttons["Urungkan"].tap()
        XCTAssert(app.buttons["Tandai sudah dibahas"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testChangeAndStopAnExercise() {
        let app = open("today")
        app.buttons["Acuan"].firstMatch.tap()
        app.buttons["Rencana"].tap()
        app.buttons["Ubah Angkat depan"].tap()
        app.buttons["Hentikan latihan ini"].tap()
        app.buttons["Hentikan latihan"].tap()
        XCTAssert(app.staticTexts["Rencana sudah diperbarui"].waitForExistence(timeout: 5))
        app.buttons["Selesai"].tap()
        app.buttons["Rencana"].tap()
        XCTAssert(app.buttons["Tambah Angkat depan, Tanpa alat"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testEraseEverything() {
        let app = open("today")
        app.buttons["Riwayat"].firstMatch.tap()
        app.buttons["Data latihan"].tap()
        app.buttons["Hapus semua data"].tap()
        app.buttons["Hapus semua"].tap()
        XCTAssert(app.staticTexts["Tinggal data di jam"].waitForExistence(timeout: 5))
        app.buttons["Tutup"].tap()
        XCTAssert(app.buttons["Mulai"].waitForExistence(timeout: 5))
    }

    @MainActor
    private func open(_ sample: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-sampel", sample]
        app.launch()
        return app
    }
}
