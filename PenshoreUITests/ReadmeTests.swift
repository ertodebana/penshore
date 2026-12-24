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
        XCTAssertTrue(app.buttons["PDF ekle"].waitForExistence(timeout: 20))
        sleep(1)
        keep("ilk-acilis")

        try openTestFile()
        XCTAssertTrue(app.buttons["Geri al"].waitForExistence(timeout: 20))
        sleep(2)

        // Başlığı çiz, cümlenin altını çiz, şekle ok koy, kenara not yaz
        app.buttons["Fosforlu"].tap()
        app.buttons["Kalın"].tap()
        draw([(0.118, 0.264), (0.62, 0.264)])
        app.buttons["Tükenmez"].tap()
        app.buttons["Orta"].tap()
        draw([(0.625, 0.402), (0.80, 0.401)])
        app.buttons["Kırmızı"].tap()
        draw([(0.215, 0.795), (0.40, 0.79)])
        draw([(0.378, 0.768), (0.40, 0.79), (0.380, 0.814)])
        app.buttons["Mavi"].tap()
        write("ATP YOK", at: (0.60, 0.735))
        sleep(1)
        keep("yazma")

        app.buttons["Parmakla çiz"].tap()
        point((0.66, 0.76)).doubleTap()
        XCTAssertTrue(app.staticTexts["250%"].waitForExistence(timeout: 5))
        sleep(2)
        keep("yakin")
    }

    /// Harfleri düz çizgilerden kurar: her harf 0-1 arası bir kutuda, çizgi çizgi.
    private func write(_ text: String, at origin: (CGFloat, CGFloat)) {
        let letters: [Character: [[(CGFloat, CGFloat)]]] = [
            "A": [[(0, 1), (0.45, 0), (0.9, 1)], [(0.2, 0.65), (0.75, 0.62)]],
            "T": [[(0, 0.03), (0.95, 0)], [(0.48, 0), (0.45, 1)]],
            "P": [[(0.1, 1), (0.12, 0), (0.7, 0.08), (0.78, 0.35), (0.12, 0.55)]],
            "Y": [[(0, 0), (0.45, 0.52), (0.9, 0)], [(0.45, 0.52), (0.4, 1)]],
            "O": [[(0.45, 0), (0.05, 0.4), (0.3, 1), (0.8, 0.75), (0.85, 0.25), (0.45, 0)]],
            "K": [[(0.1, 0), (0.08, 1)], [(0.8, 0.02), (0.1, 0.55), (0.85, 1)]]
        ]
        for (index, letter) in text.enumerated() {
            for stroke in letters[letter] ?? [] {
                draw(stroke.map { place in
                    // Hafif yukarı eğim ve sağa yatıklık: elle yazılmış gibi dursun.
                    let x = origin.0 + CGFloat(index) * 0.036 + place.0 * 0.026 - place.1 * 0.005
                    let y = origin.1 - CGFloat(index) * 0.002 + place.1 * 0.055
                    return (x, y)
                })
            }
        }
    }

    /// Boş kitaplık görüntüsünden sonra uygulamayı test PDF'iyle yeniden açar.
    private func openTestFile() throws {
        app.terminate()
        let pdf = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "Biyoloji 9", withExtension: "pdf"))
        app.launchEnvironment["PENSHORE_TEST_PDF"] = pdf.path
        app.launch()
        let file = app.buttons.containing(.staticText, identifier: "Biyoloji 9").firstMatch
        XCTAssertTrue(file.waitForExistence(timeout: 20))
        file.tap()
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
        // Yatay ekranda görüntü dönük geliyor; düz halini yeniden çiziyoruz.
        let screen = XCUIScreen.main.screenshot().image
        let format = UIGraphicsImageRendererFormat()
        format.scale = screen.scale
        let upright = UIGraphicsImageRenderer(size: screen.size, format: format).image { _ in
            screen.draw(at: .zero)
        }
        let shot = XCTAttachment(image: upright, quality: .original)
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
