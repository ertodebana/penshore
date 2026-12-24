import Combine
import PencilKit
import UIKit

enum PenKind: String, CaseIterable, Identifiable {
    case pen, pencil, highlighter, eraser
    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .pen: return "pencil.tip"
        case .pencil: return "pencil"
        case .highlighter: return "highlighter"
        case .eraser: return "eraser"
        }
    }

    var label: String {
        switch self {
        case .pen: return NSLocalizedString("Pen", comment: "")
        case .pencil: return NSLocalizedString("Pencil", comment: "")
        case .highlighter: return NSLocalizedString("Highlighter", comment: "")
        case .eraser: return NSLocalizedString("Eraser", comment: "")
        }
    }
}

/// Okuma ekranının durumu.
@MainActor
final class ReaderModel: ObservableObject {
    let session: InkSession
    let title: String
    weak var canvas: PageCanvasController?

    @Published private(set) var pageIndex = 0
    @Published var zoomPercent = 100
    @Published var canUndo = false
    @Published var canRedo = false
    @Published var isWriting = false
    @Published private(set) var isSaving = false
    @Published var saveFailed = false

    @Published var kind: PenKind = .pen { didSet { canvas?.applySettings() } }
    @Published var colorIndex = 1 { didSet { canvas?.applySettings() } }
    @Published var widthIndex = 1 { didSet { canvas?.applySettings() } }
    @Published var zoomLocked = false { didSet { canvas?.applySettings() } }
    @Published var fingerDraws = true { didSet { canvas?.applySettings() } }

    /// Kullanıcı parmak düğmesine kendisi bastıysa kalem algılanınca ayarı değiştirme.
    private(set) var fingerChosenByHand = false
    private var backgroundTask: UIBackgroundTaskIdentifier = .invalid

    init(url: URL) throws {
        session = try InkSession(url: url)
        title = url.deletingPathExtension().lastPathComponent
    }

    var pageCount: Int { session.pageCount }

    var currentTool: PKTool {
        let color = Theme.penColors[colorIndex]
        switch kind {
        case .pen:
            return inking(.pen, color: color, width: [1.2, 2.2, 4.5][widthIndex])
        case .pencil:
            return inking(.pencil, color: color, width: [2, 4, 8][widthIndex])
        case .highlighter:
            // Yarı saydam: altındaki metin siyah kalsın, solmasın.
            // Bilinen eksik: ucu yassı, kalınlığı elin açısına göre değişiyor. Kalınlığı sabit olan
            // .monoline en fazla 4 punto olabildiği için kullanılamadı.
            return inking(.marker, color: Theme.marker, width: [10, 16, 24][widthIndex])
        case .eraser:
            return PKEraserTool(.bitmap)
        }
    }

    private func inking(_ type: PKInkingTool.InkType, color: UIColor, width: CGFloat) -> PKInkingTool {
        let range = type.validWidthRange
        return PKInkingTool(type, color: color, width: min(max(width, range.lowerBound), range.upperBound))
    }

    func toggleFinger() {
        fingerChosenByHand = true
        fingerDraws.toggle()
    }

    func turnPage(by step: Int) {
        let target = pageIndex + step
        guard target >= 0, target < pageCount else { return }
        pageIndex = target
        canvas?.show(page: target)
    }

    /// Yazıları PDF'in içine kaydeder, bitince `then` çağrılır.
    func save(then: @escaping (Bool) -> Void = { _ in }) {
        canvas?.commit()
        guard session.hasUnsavedInk else { then(true); return }

        // Uygulama arka plana geçerse kaydın bitmesi için süre iste.
        endBackgroundTask()
        backgroundTask = UIApplication.shared.beginBackgroundTask { [weak self] in
            self?.endBackgroundTask()
        }
        isSaving = true
        session.save { [weak self] error in
            self?.isSaving = false
            self?.saveFailed = error != nil
            then(error == nil)
            self?.endBackgroundTask()
        }
    }

    private func endBackgroundTask() {
        guard backgroundTask != .invalid else { return }
        UIApplication.shared.endBackgroundTask(backgroundTask)
        backgroundTask = .invalid
    }
}
