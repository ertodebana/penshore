import PencilKit
import SwiftUI
import UIKit
import UIKit.UIGestureRecognizerSubclass

/// Tek bir sayfayı gösterir ve üstüne yazdırır.
///
/// Yakınlaştırmayı PKCanvasView'in kendisi yapar, böylece yazı her ölçekte net kalır.
/// PDF sayfası onun arkasındaki ayrı bir görünümdür ve tuvalin kaydırma/ölçeğini takip eder.
final class PageCanvasController: UIViewController, PKCanvasViewDelegate, UIGestureRecognizerDelegate {
    private let model: ReaderModel
    private let canvas = PKCanvasView()
    private var pageView: PageTileView?
    private var pageSize: CGSize = .zero
    private var laidOutSize: CGSize = .zero

    private var pageIndex = 0
    private var edited = false
    private var switchToPencilAfterStroke = false

    private let doubleTap = UITapGestureRecognizer()
    private var zoomLink: CADisplayLink?
    private var zoomRun: ZoomRun?

    private struct ZoomRun {
        let start: CFTimeInterval
        let from: CGFloat
        let to: CGFloat
        /// Yakınlaşırken yerinde duracak nokta: sayfadaki yeri ve ekrandaki yeri.
        let pagePoint: CGPoint
        let screenPoint: CGPoint
    }

    init(model: ReaderModel) {
        self.model = model
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) kullanılmıyor")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.desk
        view.clipsToBounds = true

        canvas.delegate = self
        canvas.backgroundColor = .clear
        canvas.isOpaque = false
        canvas.overrideUserInterfaceStyle = .light
        canvas.contentInsetAdjustmentBehavior = .never
        canvas.bouncesZoom = false
        canvas.alwaysBounceVertical = true
        canvas.frame = view.bounds
        view.addSubview(canvas)

        doubleTap.numberOfTapsRequired = 2
        doubleTap.allowedTouchTypes = [NSNumber(value: UITouch.TouchType.direct.rawValue)]
        doubleTap.addTarget(self, action: #selector(toggleZoom(_:)))
        doubleTap.delegate = self
        canvas.addGestureRecognizer(doubleTap)

        let watcher = PencilWatcher()
        watcher.cancelsTouchesInView = false
        watcher.delegate = self
        watcher.onPencil = { [weak self] in self?.pencilTouched() }
        canvas.addGestureRecognizer(watcher)

        model.canvas = self
        applySettings()
        show(page: model.pageIndex)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard view.bounds.size != laidOutSize else { return }
        laidOutSize = view.bounds.size
        canvas.frame = view.bounds
        fitWidth()
    }

    // MARK: Model'den gelen istekler

    func show(page index: Int) {
        commit()
        guard let page = model.session.page(at: index) else { return }
        let geometry = PageGeometry(page: page)

        stopZoomAnimation()
        pageView?.removeFromSuperview()
        let next = PageTileView(page: page, geometry: geometry)
        next.layer.anchorPoint = .zero
        view.insertSubview(next, belowSubview: canvas)
        pageView = next
        pageSize = geometry.size
        pageIndex = index

        edited = false
        canvas.drawing = model.session.drawing(at: index)
        canvas.undoManager?.removeAllActions()
        fitWidth()
        reportUndo()
    }

    /// Tuvaldeki son hali belgeye geçirir. Sayfa değişirken ve kaydederken çağrılır.
    func commit() {
        guard edited else { return }
        edited = false
        model.session.update(canvas.drawing, at: pageIndex)
    }

    func applySettings() {
        canvas.tool = model.currentTool
        canvas.drawingPolicy = model.fingerDraws ? .anyInput : .pencilOnly
        canvas.pinchGestureRecognizer?.isEnabled = !model.zoomLocked
        doubleTap.isEnabled = !model.fingerDraws && !model.zoomLocked
        silenceEditMenu(in: canvas)
    }

    /// PencilKit parmakla dokununca "Tümünü Seç / Boşluk Gir" menüsünü açıyor ve çift dokunmayla
    /// çakışıyor. Seçim aracı gelene kadar menüyü açan dokunuşlar kapalı.
    private func silenceEditMenu(in view: UIView) {
        for gesture in view.gestureRecognizers ?? [] where gesture !== doubleTap {
            if gesture is UITapGestureRecognizer || gesture is UILongPressGestureRecognizer {
                gesture.isEnabled = false
            }
        }
        for interaction in view.interactions where interaction is UIEditMenuInteraction {
            view.removeInteraction(interaction)
        }
        view.subviews.forEach(silenceEditMenu(in:))
    }

    func undo() {
        edited = true
        canvas.undoManager?.undo()
        reportUndo()
    }

    func redo() {
        edited = true
        canvas.undoManager?.redo()
        reportUndo()
    }

    // MARK: Yazma

    func canvasViewDidBeginUsingTool(_ canvasView: PKCanvasView) {
        edited = true
        model.isWriting = true
    }

    func canvasViewDidEndUsingTool(_ canvasView: PKCanvasView) {
        model.isWriting = false
        // PencilKit bazı dokunuşları ilk çizimden sonra ekliyor.
        silenceEditMenu(in: canvas)
        if switchToPencilAfterStroke {
            switchToPencilAfterStroke = false
            model.fingerDraws = false
        }
    }

    func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
        // Sayfa yüklenirken de çağrılıyor; yalnızca kullanıcının değişikliği kaydedilir.
        guard edited else { return }
        model.session.update(canvasView.drawing, at: pageIndex)
        reportUndo()
    }

    /// Kalem ilk değdiğinde parmakla çizim kapanır, avuç içi iz bırakmaz.
    private func pencilTouched() {
        guard model.fingerDraws, !model.fingerChosenByHand else { return }
        switchToPencilAfterStroke = true
    }

    private func reportUndo() {
        let canUndo = canvas.undoManager?.canUndo ?? false
        let canRedo = canvas.undoManager?.canRedo ?? false
        if model.canUndo != canUndo { model.canUndo = canUndo }
        if model.canRedo != canRedo { model.canRedo = canRedo }
    }

    // MARK: Yakınlaştırma

    private var fitScale: CGFloat {
        guard pageSize.width > 0, view.bounds.width > 0 else { return 1 }
        return max(0.1, (view.bounds.width - 80) / pageSize.width)
    }

    private func fitWidth() {
        guard pageSize.width > 0, view.bounds.width > 0 else { return }
        let fit = fitScale
        let whole = (view.bounds.height - 40) / pageSize.height
        canvas.minimumZoomScale = max(0.1, min(fit, whole))
        canvas.maximumZoomScale = fit * 6
        canvas.zoomScale = fit
        updateContentSize()
        // Ölçek aralığı değişince sistem kıstırma hareketini yeniden kuruyor, kilit ayarını tekrar uygula.
        applySettings()
        canvas.contentOffset = CGPoint(x: -canvas.contentInset.left, y: -canvas.contentInset.top)
        followCanvas()
    }

    private func updateContentSize() {
        let scale = canvas.zoomScale
        let size = CGSize(width: pageSize.width * scale, height: pageSize.height * scale)
        if abs(canvas.contentSize.width - size.width) > 0.5 || abs(canvas.contentSize.height - size.height) > 0.5 {
            canvas.contentSize = size
        }
        let side = max(16, (view.bounds.width - size.width) / 2)
        let insets = UIEdgeInsets(top: 16, left: side, bottom: 104, right: side)
        if canvas.contentInset != insets { canvas.contentInset = insets }
    }

    private func followCanvas() {
        guard let pageView else { return }
        let scale = canvas.zoomScale
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        pageView.transform = CGAffineTransform(scaleX: scale, y: scale)
        pageView.center = CGPoint(x: -canvas.contentOffset.x, y: -canvas.contentOffset.y)
        CATransaction.commit()

        let percent = Int((scale / fitScale * 100).rounded())
        if model.zoomPercent != percent {
            // SwiftUI görünüm güncellerken yayın yapmamak için bir sonraki tura bırakılıyor.
            DispatchQueue.main.async { [model] in model.zoomPercent = percent }
        }
    }

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        followCanvas()
    }

    func scrollViewDidZoom(_ scrollView: UIScrollView) {
        updateContentSize()
        followCanvas()
    }

    @objc private func toggleZoom(_ gesture: UITapGestureRecognizer) {
        let scale = canvas.zoomScale
        let point = gesture.location(in: view)
        let pagePoint = CGPoint(
            x: (canvas.contentOffset.x + point.x) / scale,
            y: (canvas.contentOffset.y + point.y) / scale
        )
        let target = scale > fitScale * 1.2 ? fitScale : fitScale * 2.5
        stopZoomAnimation()
        zoomRun = ZoomRun(
            start: CACurrentMediaTime(), from: scale, to: target, pagePoint: pagePoint, screenPoint: point
        )
        let link = CADisplayLink(target: self, selector: #selector(stepZoom))
        link.add(to: .main, forMode: .common)
        zoomLink = link
    }

    @objc private func stepZoom() {
        guard let run = zoomRun else { stopZoomAnimation(); return }
        let time = min(1, (CACurrentMediaTime() - run.start) / 0.24)
        let eased = CGFloat(1 - pow(1 - time, 3))
        let scale = run.from + (run.to - run.from) * eased

        canvas.zoomScale = scale
        updateContentSize()
        canvas.contentOffset = clamped(CGPoint(
            x: run.pagePoint.x * scale - run.screenPoint.x,
            y: run.pagePoint.y * scale - run.screenPoint.y
        ))
        followCanvas()
        if time >= 1 { stopZoomAnimation() }
    }

    private func stopZoomAnimation() {
        zoomLink?.invalidate()
        zoomLink = nil
        zoomRun = nil
    }

    private func clamped(_ offset: CGPoint) -> CGPoint {
        let inset = canvas.contentInset
        let maxX = max(-inset.left, canvas.contentSize.width + inset.right - canvas.bounds.width)
        let maxY = max(-inset.top, canvas.contentSize.height + inset.bottom - canvas.bounds.height)
        return CGPoint(x: min(max(offset.x, -inset.left), maxX), y: min(max(offset.y, -inset.top), maxY))
    }

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
    ) -> Bool {
        true
    }
}

/// Dokunanın Apple Pencil olduğunu fark eder, dokunuşa karışmaz.
private final class PencilWatcher: UIGestureRecognizer {
    var onPencil: (() -> Void)?

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        if touches.contains(where: { $0.type == .pencil }) { onPencil?() }
        state = .failed
    }
}

struct PageCanvas: UIViewControllerRepresentable {
    let model: ReaderModel

    func makeUIViewController(context: Context) -> PageCanvasController {
        PageCanvasController(model: model)
    }

    func updateUIViewController(_ controller: PageCanvasController, context: Context) {}
}
