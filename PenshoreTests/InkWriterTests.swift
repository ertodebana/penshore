import PDFKit
import PencilKit
import XCTest
@testable import Penshore

/// Projenin en riskli yeri: yazı gerçekten PDF'in içine giriyor mu ve geri okunabiliyor mu?
final class InkWriterTests: XCTestCase {
    private var file: URL!

    override func setUpWithError() throws {
        file = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).pdf")
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: file)
    }

    func testInkComesBackEditable() throws {
        try makePDF()
        try InkWriter.embed([0: line(y: 100)], into: file)

        let restored = try XCTUnwrap(InkWriter.drawing(in: try page(0)))
        XCTAssertEqual(restored.strokes.count, 1)
        XCTAssertEqual(restored.bounds.midY, 100, accuracy: 4)
        XCTAssertNil(InkWriter.drawing(in: try page(1)))
    }

    func testInkIsVisibleInOtherReaders() throws {
        try makePDF()
        try InkWriter.embed([0: line(y: 100)], into: file)
        try assertInk(onlyNear: 100)
    }

    func testSavingAgainReplacesInsteadOfStacking() throws {
        try makePDF()
        try InkWriter.embed([0: line(y: 100)], into: file)
        try InkWriter.embed([0: line(y: 300)], into: file)

        XCTAssertEqual(try page(0).annotations.count, 1)
        try assertInk(onlyNear: 300)
    }

    func testErasingEverythingRemovesTheInk() throws {
        try makePDF()
        try InkWriter.embed([0: line(y: 100)], into: file)
        try InkWriter.embed([0: PKDrawing()], into: file)

        XCTAssertEqual(try page(0).annotations.count, 0)
    }

    func testRotatedPage() throws {
        try makePDF { $0.rotation = 90 }
        try InkWriter.embed([0: line(y: 100)], into: file)
        try assertInk(onlyNear: 100)
    }

    func testCroppedPage() throws {
        try makePDF { $0.setBounds(CGRect(x: 40, y: 60, width: 320, height: 480), for: .cropBox) }
        try InkWriter.embed([0: line(y: 100)], into: file)
        try assertInk(onlyNear: 100)
    }

    func testUnsavedInkSurvivesReopening() throws {
        try makePDF()
        let first = try InkSession(url: file)
        first.update(line(y: 100), at: 1)
        // Çalışma dosyası yarım saniye sonra yazılıyor.
        RunLoop.main.run(until: Date().addingTimeInterval(1.2))

        let second = try InkSession(url: file)
        XCTAssertTrue(second.hasUnsavedInk)
        XCTAssertEqual(second.drawing(at: 1).strokes.count, 1)

        let done = expectation(description: "kayıt")
        second.save { error in
            XCTAssertNil(error)
            done.fulfill()
        }
        wait(for: [done], timeout: 20)
        XCTAssertFalse(second.hasUnsavedInk)
        XCTAssertEqual(InkWriter.drawing(in: try page(1))?.strokes.count, 1)
    }

    /// Fosforlu bir satırı kaplayacak kadar kalın olabilmeli.
    @MainActor
    func testHighlighterIsWideEnough() throws {
        try makePDF()
        let model = try ReaderModel(url: file)
        model.kind = .highlighter
        model.widthIndex = 2
        let tool = try XCTUnwrap(model.currentTool as? PKInkingTool)
        XCTAssertGreaterThanOrEqual(tool.width, 20, "izin verilen aralık: \(tool.inkType.validWidthRange)")
    }

    // MARK: Yardımcılar

    private func makePDF(change: ((PDFPage) -> Void)? = nil) throws {
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 400, height: 600))
        let data = renderer.pdfData { context in
            context.beginPage()
            context.beginPage()
        }
        let document = try XCTUnwrap(PDFDocument(data: data))
        if let change { change(try XCTUnwrap(document.page(at: 0))) }
        XCTAssertTrue(document.write(to: file))
    }

    private func page(_ index: Int) throws -> PDFPage {
        let document = try XCTUnwrap(PDFDocument(url: file))
        let page = try XCTUnwrap(document.page(at: index))
        // Sayfa belgesini zayıf tutuyor; test boyunca yaşasın.
        opened.append(document)
        return page
    }
    private var opened: [PDFDocument] = []

    /// Sayfanın göründüğü haliyle, üstten `y` uzaklıkta yatay siyah çizgi.
    private func line(y: CGFloat) -> PKDrawing {
        let points = stride(from: CGFloat(60), through: 220, by: 8).enumerated().map { index, x in
            PKStrokePoint(
                location: CGPoint(x: x, y: y), timeOffset: Double(index) * 0.01,
                size: CGSize(width: 6, height: 6), opacity: 1, force: 1, azimuth: 0, altitude: .pi / 2
            )
        }
        let path = PKStrokePath(controlPoints: points, creationDate: Date())
        return PKDrawing(strokes: [PKStroke(ink: PKInk(.pen, color: .black), path: path)])
    }

    /// Dosyayı sıfırdan açıp çizer; siyahın yalnızca beklenen satırda olduğuna bakar.
    /// Sayfanın tamamına yayılan "X" hatası da burada yakalanır.
    private func assertInk(onlyNear y: CGFloat, line source: UInt = #line) throws {
        let page = try self.page(0)
        let size = PageGeometry(page: try XCTUnwrap(page.pageRef)).size
        let image = page.thumbnail(of: size, for: .cropBox)
        let cg = try XCTUnwrap(image.cgImage)

        let width = Int(size.width), height = Int(size.height)
        var pixels = [UInt8](repeating: 255, count: width * height)
        let context = try XCTUnwrap(CGContext(
            data: &pixels, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width,
            space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue
        ))
        context.setFillColor(gray: 1, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.draw(cg, in: CGRect(x: 0, y: 0, width: width, height: height))
        context.flush()

        // Kenar çizgisi/gölge ihtimaline karşı dış 3 piksel sayılmaz.
        var dark: [(x: Int, y: Int)] = []
        for row in 3..<(height - 3) {
            for column in 3..<(width - 3) where pixels[row * width + column] < 128 {
                dark.append((column, row))
            }
        }
        XCTAssertGreaterThan(dark.count, 200, "Yazı PDF'te görünmüyor", line: source)
        let stray = dark.filter { abs(CGFloat($0.y) - y) > 10 || $0.x < 50 || $0.x > 232 }
        XCTAssertTrue(stray.isEmpty, "Yazı yanlış yerde: \(stray.prefix(3))", line: source)
    }
}
