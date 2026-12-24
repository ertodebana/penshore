import PDFKit
import PencilKit

/// Açık olan PDF ve üstündeki yazılar.
///
/// Yazarken her değişiklik önce küçük bir çalışma dosyasına kaydedilir (hızlı, kalemi takmaz).
/// PDF'in içine yazma işi belge kapanırken, uygulama arka plana geçerken ve paylaşırken yapılır.
/// Uygulama çökerse çalışma dosyaları durduğu için yazı bir sonraki açılışta geri gelir.
final class InkSession {
    let url: URL
    let pageCount: Int

    private let document: PDFDocument
    private var drawings: [Int: PKDrawing] = [:]
    private var versions: [Int: Int] = [:]
    private var unsaved: Set<Int> = []
    private var pendingWork: [Int: DispatchWorkItem] = [:]

    /// Diske yazan her şey bu sıradan geçer, böylece iki kayıt birbirine karışmaz.
    private static let disk = DispatchQueue(label: "app.penshore.disk", qos: .userInitiated)

    init(url: URL) throws {
        guard let document = PDFDocument(url: url) else { throw InkError.cannotOpen }
        if document.isLocked { throw InkError.locked }
        guard document.pageCount > 0 else { throw InkError.cannotOpen }

        self.url = url
        self.document = document
        self.pageCount = document.pageCount
        recoverWork()
    }

    // MARK: Sayfalar

    func page(at index: Int) -> CGPDFPage? {
        document.page(at: index)?.pageRef
    }

    func drawing(at index: Int) -> PKDrawing {
        if let known = drawings[index] { return known }
        let stored = document.page(at: index).flatMap { InkWriter.drawing(in: $0) } ?? PKDrawing()
        drawings[index] = stored
        return stored
    }

    func update(_ drawing: PKDrawing, at index: Int) {
        drawings[index] = drawing
        versions[index, default: 0] += 1
        unsaved.insert(index)

        // Çalışma dosyası: son değişiklikten yarım saniye sonra.
        pendingWork[index]?.cancel()
        let file = InkSession.workFile(for: url, page: index)
        let item = DispatchWorkItem { InkSession.writeWork(drawing, to: file) }
        pendingWork[index] = item
        InkSession.disk.asyncAfter(deadline: .now() + 0.5, execute: item)
    }

    // MARK: PDF'in içine kaydetme

    var hasUnsavedInk: Bool { !unsaved.isEmpty }

    /// Ana iş parçacığından çağrılır, sonucu da orada bildirir.
    func save(completion: @escaping (Error?) -> Void) {
        let pages = unsaved
        guard !pages.isEmpty else { completion(nil); return }

        var batch: [Int: PKDrawing] = [:]
        var saved: [Int: Int] = [:]
        for index in pages {
            pendingWork[index]?.cancel()
            pendingWork[index] = nil
            batch[index] = drawings[index] ?? PKDrawing()
            saved[index] = versions[index, default: 0]
        }

        let url = self.url
        InkSession.disk.async {
            // Önce güvenli kopya: PDF'e yazma yarıda kalsa bile yazı kaybolmaz.
            for (index, drawing) in batch {
                InkSession.writeWork(drawing, to: InkSession.workFile(for: url, page: index))
            }
            let failure: Error?
            do {
                try autoreleasepool { try InkWriter.embed(batch, into: url) }
                failure = nil
            } catch {
                failure = error
            }

            DispatchQueue.main.async {
                if failure == nil {
                    // Kayıt sürerken yeniden yazılan sayfalar kaydedilmemiş sayılmaya devam eder.
                    for (index, version) in saved where self.versions[index, default: 0] == version {
                        self.unsaved.remove(index)
                        let file = InkSession.workFile(for: url, page: index)
                        InkSession.disk.async { try? FileManager.default.removeItem(at: file) }
                    }
                }
                completion(failure)
            }
        }
    }

    // MARK: Çalışma dosyaları

    static func discardWork(for url: URL) {
        let folder = workFolder(for: url)
        disk.async { try? FileManager.default.removeItem(at: folder) }
    }

    private func recoverWork() {
        let folder = InkSession.workFolder(for: url)
        // Aynı dosya az önce kapatıldıysa sıradaki yazma işlerinin bitmesini bekle.
        let files: [URL] = InkSession.disk.sync {
            (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        }
        for file in files {
            guard let index = Int(file.deletingPathExtension().lastPathComponent), index < pageCount,
                  let data = try? Data(contentsOf: file), let drawing = try? PKDrawing(data: data)
            else { continue }
            drawings[index] = drawing
            unsaved.insert(index)
        }
    }

    private static func workFolder(for url: URL) -> URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Ink", isDirectory: true)
            .appendingPathComponent(url.lastPathComponent, isDirectory: true)
    }

    private static func workFile(for url: URL, page: Int) -> URL {
        workFolder(for: url).appendingPathComponent("\(page)").appendingPathExtension("ink")
    }

    private static func writeWork(_ drawing: PKDrawing, to file: URL) {
        try? FileManager.default.createDirectory(
            at: file.deletingLastPathComponent(), withIntermediateDirectories: true
        )
        try? drawing.dataRepresentation().write(to: file, options: .atomic)
    }
}
