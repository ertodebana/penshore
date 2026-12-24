import UIKit

/// PDF sayfasını parça parça çizer; yakınlaştırınca parçalar yeniden, net olarak çizilir.
final class PageTileView: UIView {
    init(page: CGPDFPage, geometry: PageGeometry) {
        super.init(frame: CGRect(origin: .zero, size: geometry.size))
        backgroundColor = .white
        isUserInteractionEnabled = false

        let tiles = PDFTiledLayer(page: page, geometry: geometry, scale: UIScreen.main.scale)
        tiles.frame = bounds
        layer.addSublayer(tiles)
        tiles.setNeedsDisplay()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) kullanılmıyor")
    }
}

/// Arka planda çizdiği için UIView yerine doğrudan katman olarak yazıldı.
private final class PDFTiledLayer: CATiledLayer {
    private var page: CGPDFPage?
    private var pageToView: CGAffineTransform = .identity
    private var pageSize: CGSize = .zero
    private let lock = NSLock()

    init(page: CGPDFPage, geometry: PageGeometry, scale: CGFloat) {
        self.page = page
        self.pageToView = geometry.pageToView
        self.pageSize = geometry.size
        super.init()
        contentsScale = scale
        tileSize = CGSize(width: 1024, height: 1024)
        levelsOfDetail = 4
        levelsOfDetailBias = 3
    }

    override init(layer: Any) {
        if let other = layer as? PDFTiledLayer {
            page = other.page
            pageToView = other.pageToView
            pageSize = other.pageSize
        }
        super.init(layer: layer)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) kullanılmıyor")
    }

    override class func fadeDuration() -> CFTimeInterval { 0 }

    override func draw(in context: CGContext) {
        guard let page else { return }
        context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        context.fill(CGRect(origin: .zero, size: pageSize))

        context.saveGState()
        context.translateBy(x: 0, y: pageSize.height)
        context.scaleBy(x: 1, y: -1)
        context.concatenate(pageToView)
        context.clip(to: page.getBoxRect(.cropBox))
        context.interpolationQuality = .high

        // Aynı PDF sayfasını iki parça aynı anda çizmesin.
        lock.lock()
        context.drawPDFPage(page)
        lock.unlock()
        context.restoreGState()
    }
}
