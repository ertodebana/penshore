<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/logo-beyaz.svg">
    <img src="docs/logo.svg" alt="Penshore" width="420">
  </picture>
</p>

<p align="center">
  PDF oku, üstüne yaz. Yazdıkların dosyanın içinde kalsın.
</p>

<p align="center">
  <a href="../../actions/workflows/build.yml"><img src="../../actions/workflows/build.yml/badge.svg?branch=main" alt="Derleme durumu"></a>
</p>

![Bir ders sayfasında fosforluyla çizilmiş başlık, altı çizili cümle ve elle yazılmış not](docs/screens/yazma.png)

| Yakınlaştırınca yazı net kalır | İlk açılış |
|---|---|
| ![Sayfa yüzde 250 yakınlaştırılmış, metin ve yazı net](docs/screens/yakin.png) | ![Boş kitaplık, PDF ekle düğmesi ve gün batımı çizimi](docs/screens/ilk-acilis.png) |

Penshore, iPad için sade bir PDF okuyucu. Şu anki sürüm küçük bir **kalem denemesi** ve tek bir
soruya cevap arıyor: bu iPad'de yazmak iyi hissettiriyor mu?

- Tükenmez, kurşun, fosforlu, silgi; dört renk, üç kalınlık
- Çift dokunarak ya da kıstırarak yakınlaştırma, zoom kilidi
- Kalem değince parmakla çizim kapanır, yazarken kalem çubuğu solar
- Yazı PDF'in içine kaydolur, başka uygulamalarda da görünür, sonradan silinebilir

**Gerekenler:** iPadOS 17 ve üstü (iPad 6 dahil), derlemek için Mac ve Xcode. Dış kütüphane yok.

> GitHub'ın Mac'inde Xcode 26.6 ile derleniyor; kayıt testleri ve sanal iPad'de gezinti testi
> geçiyor. Gerçek iPad'de ve Apple Pencil'la henüz denenmedi. Denersen
> [nasıl hissettirdiğini anlat](../../issues/new/choose).

## iPad'e kurma (Mac'i olan arkadaş için)

1. `Penshore.xcodeproj` dosyasını Xcode'da aç.
2. Xcode > Settings > Accounts bölümünden Apple hesabını ekle.
3. Solda en üstteki **Penshore** projesine, sonra **Signing & Capabilities** sekmesine gel.
   **Team** olarak hesabını seç. "Bundle identifier" hatası verirse `app.penshore.trial`
   sonuna kendi adını ekle.
4. iPad'i kabloyla bağla, iPad'de **Güven**'e bas.
5. iPad'de Ayarlar > Gizlilik ve Güvenlik > **Geliştirici Modu**'nu aç, iPad yeniden başlasın.
6. Xcode'un üst çubuğundan iPad'i seç, ▶ tuşuna bas.
7. Açılmazsa iPad'de Ayarlar > Genel > VPN ve Aygıt Yönetimi'nden hesaba güven.

Ücretsiz Apple hesabıyla kurulan uygulama yedi gün sonra açılmaz olur, 6. adımı tekrarlamak yeter.

## Mac olmadan derlenip derlenmediğini görme

Klasörü GitHub'da bir repoya gönder. `.github/workflows/build.yml` GitHub'ın Mac makinesinde
projeyi derler, testleri çalıştırır ve sanal iPad'den ekran görüntüleri alır. Görüntüler
Actions sayfasında ilgili çalışmanın altındaki `screens-and-log` dosyasında. iPad'e kurulum yapmaz.

## Denerken bakılacaklar

Kendi PDF'lerinle dene. Biri metinli bir kitap, biri taranmış sayfalar olsun.

1. **Gecikme:** Hızlı yazarken çizgi kalem ucunu geriden mi takip ediyor?
2. **Avuç içi:** Elini ekrana dayayınca iz kalıyor mu? (Kalem ilk değdiğinde parmakla çizim kapanır.)
3. **Yakınlaştırma:** Yakınlaştırınca yazı ve sayfa net mi? İkisi birbirinden kayıyor mu?
   Çift dokunma ve kilit düğmesi iş görüyor mu?
4. **Fosforlu:** Kalınlığı elinin açısına göre değişiyor mu, rahatsız ediyor mu?
5. **Kalem çubuğu:** Yazarken solması rahat mı, rahatsız mı ediyor?
6. **Kayıt:** Yaz, Kitaplık'a dön, dosyayı Dosyalar uygulamasından aç. Yazı orada görünüyor mu?
   Penshore'da yeniden açınca silgiyle silinebiliyor mu?
7. **Taranmış PDF:** Yazarken ya da sayfa çevirirken takılma var mı?

## Bu denemede olmayanlar

Şekil, seçip taşıma, metin kutusu, yazma penceresi, arama, yer imi, klasörler, sayfa küçük
resimleri. Şifreli PDF açılmaz. PDF'te başka uygulamayla eklenmiş notlar dosyada durur ama
bu sürümde ekranda görünmez.

Linux (GNOME) sürümü ayrı repoda: [penshore-gnome](https://github.com/ertodebana/penshore-gnome).

## Katkı

Hata bildirmek, fikir vermek ya da kod göndermek için [CONTRIBUTING.md](CONTRIBUTING.md)'ye bak.

## Kod nerede ne yapıyor

| Dosya | İş |
|---|---|
| `PageCanvasController.swift` | Kalem, yakınlaştırma, kaydırma |
| `PageTileView.swift` | PDF sayfasını net çizme |
| `InkWriter.swift` | Yazıyı PDF'e gömme ve geri okuma |
| `InkSession.swift` | Otomatik kayıt, çökme sonrası kurtarma |
| `PageGeometry.swift` | Döndürülmüş ve kırpılmış sayfalar |
| `ReaderView.swift`, `HomeView.swift` | Ekranlar |
| `InkWriterTests.swift` | Kayıt testleri |
| `ScreensTests.swift` | Uygulamayı gezen test |
| `ReadmeTests.swift` | Bu sayfadaki ekran görüntülerini çeken test |
