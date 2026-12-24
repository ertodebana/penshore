import Combine
import Foundation

struct LibraryFile: Identifiable, Hashable {
    let url: URL
    let modified: Date
    var id: URL { url }
    var title: String { url.deletingPathExtension().lastPathComponent }
}

/// PDF'ler uygulamanın Documents klasöründe durur; Dosyalar uygulamasından da görünür.
final class Library: ObservableObject {
    @Published private(set) var files: [LibraryFile] = []

    static var folder: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    func reload() {
        let keys: [URLResourceKey] = [.contentModificationDateKey]
        let urls = (try? FileManager.default.contentsOfDirectory(
            at: Library.folder, includingPropertiesForKeys: keys, options: [.skipsHiddenFiles]
        )) ?? []
        files = urls
            .filter { $0.pathExtension.lowercased() == "pdf" }
            .map { url in
                let values = try? url.resourceValues(forKeys: Set(keys))
                return LibraryFile(url: url, modified: values?.contentModificationDate ?? .distantPast)
            }
            .sorted { $0.modified > $1.modified }
    }

    /// Dışarıdan seçilen PDF'i kopyalar. Aslına dokunulmaz.
    func add(_ source: URL) throws -> LibraryFile {
        let scoped = source.startAccessingSecurityScopedResource()
        defer { if scoped { source.stopAccessingSecurityScopedResource() } }

        let target = Library.freeURL(for: source.deletingPathExtension().lastPathComponent)
        try FileManager.default.copyItem(at: source, to: target)
        reload()
        return LibraryFile(url: target, modified: Date())
    }

    func addSample() throws -> LibraryFile {
        guard let sample = Bundle.main.url(forResource: "Sample", withExtension: "pdf") else {
            throw CocoaError(.fileNoSuchFile)
        }
        return try add(sample)
    }

    func delete(_ file: LibraryFile) {
        try? FileManager.default.removeItem(at: file.url)
        InkSession.discardWork(for: file.url)
        reload()
    }

    private static func freeURL(for name: String) -> URL {
        var url = folder.appendingPathComponent(name).appendingPathExtension("pdf")
        var number = 2
        while FileManager.default.fileExists(atPath: url.path) {
            url = folder.appendingPathComponent("\(name) \(number)").appendingPathExtension("pdf")
            number += 1
        }
        return url
    }
}
