import PDFKit
import PencilKit

enum InkError: Error {
    case cannotOpen
    case locked
    case cannotWrite
    case verificationFailed
}

/// Bir sayfadaki el yazısını PDF'in içine koyan işaretleme.
///
/// PDFKit dosyayı yazarken `draw` metodunu çağırıp görüntüyü PDF'e gömer, böylece yazı
/// başka uygulamalarda da görünür. Yazının düzenlenebilir hali ayrıca gizli bir alanda durur.
final class InkAnnotation: PDFAnnotation {
    private var image: CGImage?
    private var displayRect: CGRect = .null
    private var displayToPage: CGAffineTransform = .identity

    init(drawing: PKDrawing, geometry: PageGeometry) {
        let pageRect = CGRect(origin: .zero, size: geometry.size)
        var rect = drawing.bounds.insetBy(dx: -2, dy: -2).intersection(pageRect)
        if rect.isNull || rect.isEmpty { rect = CGRect(x: 0, y: 0, width: 1, height: 1) }

        super.init(bounds: rect.applying(geometry.displayToPage), forType: .stamp, withProperties: nil)

        displayRect = rect
        displayToPage = geometry.displayToPage

        // Baskıda da net dursun, ama çok büyük yazılarda bellek taşmasın.
        let scale = min(4, (12_000_000 / (rect.width * rect.height)).squareRoot())
        UITraitCollection(userInterfaceStyle: .light).performAsCurrent {
            image = drawing.image(from: rect, scale: scale).cgImage
        }
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }

    // super.draw çağrılmıyor: içi boş damga tipinde PDFKit sayfaya "X" çiziyor.
    override func draw(with box: PDFDisplayBox, in context: CGContext) {
        guard let image else { return }
        context.saveGState()
        context.concatenate(displayToPage)
        context.translateBy(x: 0, y: displayRect.minY + displayRect.maxY)
        context.scaleBy(x: 1, y: -1)
        context.interpolationQuality = .high
        context.draw(image, in: displayRect)
        context.restoreGState()
    }
}

/// El yazısını PDF'e yazar ve PDF'ten geri okur.
enum InkWriter {
    static let dataKey = PDFAnnotationKey(rawValue: "PenshoreInk")

    /// Verilen sayfaların yazısını dosyaya gömer. Boş çizim, o sayfadaki yazıyı kaldırır.
    ///
    /// Önce geçici dosyaya yazar, onu yeniden açıp yazının geri okunabildiğini doğrular,
    /// ancak ondan sonra asıl dosyanın yerine koyar. Yarıda kalırsa asıl dosya bozulmaz.
    static func embed(_ drawings: [Int: PKDrawing], into url: URL) throws {
        guard let document = PDFDocument(url: url) else { throw InkError.cannotOpen }
        if document.isLocked { throw InkError.locked }

        for (index, drawing) in drawings {
            guard let page = document.page(at: index), let ref = page.pageRef else { continue }
            for annotation in page.annotations where payload(of: annotation) != nil {
                page.removeAnnotation(annotation)
            }
            if drawing.strokes.isEmpty { continue }

            let annotation = InkAnnotation(drawing: drawing, geometry: PageGeometry(page: ref))
            let text = drawing.dataRepresentation().base64EncodedString()
            _ = annotation.setValue(text, forAnnotationKey: dataKey)
            page.addAnnotation(annotation)
        }

        let temporary = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("pdf")
        defer { try? FileManager.default.removeItem(at: temporary) }

        guard document.write(to: temporary) else { throw InkError.cannotWrite }
        try verify(temporary, pageCount: document.pageCount, drawings: drawings)
        _ = try FileManager.default.replaceItemAt(url, withItemAt: temporary)
    }

    /// Sayfaya daha önce gömülmüş yazıyı düzenlenebilir olarak döndürür.
    static func drawing(in page: PDFPage) -> PKDrawing? {
        for annotation in page.annotations {
            if let data = payload(of: annotation), let drawing = try? PKDrawing(data: data) {
                return drawing
            }
        }
        return nil
    }

    private static func verify(_ url: URL, pageCount: Int, drawings: [Int: PKDrawing]) throws {
        guard let copy = PDFDocument(url: url), copy.pageCount == pageCount else {
            throw InkError.verificationFailed
        }
        for (index, drawing) in drawings {
            guard let page = copy.page(at: index) else { continue }
            let restored = InkWriter.drawing(in: page)?.strokes.count ?? 0
            if restored != drawing.strokes.count { throw InkError.verificationFailed }
        }
    }

    private static func payload(of annotation: PDFAnnotation) -> Data? {
        let slashed = PDFAnnotationKey(rawValue: "/PenshoreInk")
        let value = annotation.value(forAnnotationKey: dataKey) ?? annotation.value(forAnnotationKey: slashed)

        if let text = value as? String {
            return Data(base64Encoded: text, options: .ignoreUnknownCharacters)
        }
        if let raw = value as? Data {
            return Data(base64Encoded: raw, options: .ignoreUnknownCharacters) ?? raw
        }
        return nil
    }
}
