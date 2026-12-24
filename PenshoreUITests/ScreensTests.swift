import XCTest

/// Uygulamayı gerçek dokunuşlarla gezer ve ekran görüntülerini saklar.
final class ScreensTests: XCTestCase {
    private let app = XCUIApplication()

    override func setUpWithError() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .landscapeLeft
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
    }

    func testWriteZoomSaveAndReopen() throws {
        // İlk açılış
        let sample = app.buttons["Try the sample page"]
        XCTAssertTrue(sample.waitForExistence(timeout: 20))
        keep("1-first-open")

        // Parmakla yaz
        sample.tap()
        let undo = app.buttons["Undo"]
        XCTAssertTrue(undo.waitForExistence(timeout: 20))
        sleep(2)
        XCTAssertFalse(undo.isEnabled)
        draw(from: (0.30, 0.45), to: (0.55, 0.45))
        app.buttons["Red"].tap()
        app.buttons["Thick"].tap()
        draw(from: (0.30, 0.52), to: (0.55, 0.60))
        app.buttons["Highlighter"].tap()
        draw(from: (0.12, 0.30), to: (0.40, 0.30))
        sleep(1)
        XCTAssertTrue(undo.isEnabled)
        keep("2-writing")

        // Parmakla çizim kapalıyken çift dokunma yakınlaştırır
        app.buttons["Draw with finger"].tap()
        XCTAssertTrue(app.staticTexts["100%"].exists)
        point(0.42, 0.50).doubleTap()
        XCTAssertTrue(app.staticTexts["250%"].waitForExistence(timeout: 5))
        sleep(2)
        // Apple'ın düzenleme menüsü araya girmemeli
        XCTAssertFalse(app.descendants(matching: .any)["Select All"].exists)
        point(0.70, 0.60).tap()
        sleep(1)
        XCTAssertFalse(app.descendants(matching: .any)["Select All"].exists)
        keep("3-zoomed")

        // Geri al, yinele, sayfa çevir
        undo.tap()
        XCTAssertTrue(app.buttons["Redo"].isEnabled)
        app.buttons["Redo"].tap()
        app.buttons["Next page"].tap()
        XCTAssertTrue(app.staticTexts["2 / 3"].waitForExistence(timeout: 5))
        sleep(2)
        keep("4-scanned-page")

        // Kaydet, listeye dön, yeniden aç
        app.buttons["Library"].tap()
        let file = app.buttons.containing(.staticText, identifier: "Sample").firstMatch
        XCTAssertTrue(file.waitForExistence(timeout: 20))
        sleep(1)
        keep("5-library")
        file.tap()
        XCTAssertTrue(undo.waitForExistence(timeout: 20))
        sleep(2)
        keep("6-reopened")
    }

    private func point(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
        app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y))
    }

    private func draw(from start: (CGFloat, CGFloat), to end: (CGFloat, CGFloat)) {
        point(start.0, start.1).press(forDuration: 0.05, thenDragTo: point(end.0, end.1))
    }

    private func keep(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
