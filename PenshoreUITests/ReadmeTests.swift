import XCTest

/// README'deki ekran görüntülerini üretir. Yalnızca "Update screenshots" iş akışında çalışır.
final class ReadmeTests: XCTestCase {
    private let app = XCUIApplication()

    override func setUpWithError() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .landscapeLeft
        app.launchArguments = ["-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR"]
        app.launch()
    }

    func testScreens() throws {
        let sample = app.buttons["Örnek sayfayla dene"]
        XCTAssertTrue(sample.waitForExistence(timeout: 20))
        sleep(1)
        keep("ilk-acilis")

        sample.tap()
        XCTAssertTrue(app.buttons["Geri al"].waitForExistence(timeout: 20))
        sleep(2)
        keep("sayfa")

        app.buttons["Fosforlu"].tap()
        draw([(0.12, 0.30), (0.30, 0.30)])
        app.buttons["Tükenmez"].tap()
        draw([(0.62, 0.40), (0.72, 0.40)])
        sleep(1)
        keep("yazma")

        app.buttons["Kitaplık"].tap()
        XCTAssertTrue(app.buttons["Örnek sayfa"].waitForExistence(timeout: 20))
        sleep(1)
        keep("kitaplik")
    }

    /// Noktaları sırayla düz çizgilerle birleştirir.
    private func draw(_ points: [(CGFloat, CGFloat)]) {
        for (start, end) in zip(points, points.dropFirst()) {
            point(start).press(forDuration: 0.03, thenDragTo: point(end))
        }
    }

    private func point(_ place: (CGFloat, CGFloat)) -> XCUICoordinate {
        app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: place.0, dy: place.1))
    }

    private func keep(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
