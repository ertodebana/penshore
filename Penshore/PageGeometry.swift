import CoreGraphics

/// Ekrandaki sayfa ile PDF'in kendi koordinatları arasındaki dönüşüm.
///
/// "Ekran" uzayı: sol üst köşe (0,0), y aşağı doğru artar, ölçü PDF puntosu.
/// Döndürülmüş ve kırpılmış sayfalar da burada çözülür, kodun geri kalanı bunu bilmez.
struct PageGeometry {
    /// Sayfanın göründüğü haliyle boyutu (döndürme uygulanmış).
    let size: CGSize
    /// PDF sayfa uzayı -> sol alt köşesi (0,0) olan görünen sayfa.
    let pageToView: CGAffineTransform
    /// Ekran uzayı -> PDF sayfa uzayı.
    let displayToPage: CGAffineTransform

    init(page: CGPDFPage) {
        let box = page.getBoxRect(.cropBox)
        let turned = abs(page.rotationAngle) % 180 != 0
        let size = turned ? CGSize(width: box.height, height: box.width) : box.size

        let pageToView = page.getDrawingTransform(
            .cropBox, rect: CGRect(origin: .zero, size: size), rotate: 0, preserveAspectRatio: true
        )
        let flip = CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: size.height)

        self.size = size
        self.pageToView = pageToView
        self.displayToPage = flip.concatenating(pageToView.inverted())
    }
}
