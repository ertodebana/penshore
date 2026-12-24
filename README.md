# Penshore: kalem denemesi

iPad'de PDF açıp üstüne yazdıran ve yazıyı PDF'in içine kaydeden küçük bir uygulama.
Amacı tek bir soruya cevap vermek: **bu iPad'de yazmak iyi hissettiriyor mu?**

- iPadOS 17 ve üstü (iPad 6 dahil), yalnızca iPad
- Xcode 15 veya üstü
- Dış kütüphane yok

> GitHub'ın Mac'inde Xcode 26.6 ile derlendi; kayıt testleri ve sanal iPad'de dokunarak gezme
> testi geçti. Gerçek iPad'de ve Apple Pencil'la henüz denenmedi.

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

"Örnek sayfayla dene" üç sayfalık bir PDF açar: normal metin, taranmış sayfa, çizgili boş sayfa.

1. **Gecikme:** Hızlı yazarken çizgi kalem ucunu geriden mi takip ediyor?
2. **Avuç içi:** Elini ekrana dayayınca iz kalıyor mu? (Kalem ilk değdiğinde parmakla çizim kapanır.)
3. **Yakınlaştırma:** Yakınlaştırınca yazı ve sayfa net mi? İkisi birbirinden kayıyor mu?
   Çift dokunma ve kilit düğmesi iş görüyor mu?
4. **Kalem çubuğu:** Yazarken solması rahat mı, rahatsız mı ediyor?
5. **Kayıt:** Yaz, Kitaplık'a dön, dosyayı Dosyalar uygulamasından aç. Yazı orada görünüyor mu?
   Penshore'da yeniden açınca silgiyle silinebiliyor mu?
6. **Taranmış sayfa:** İkinci sayfada takılma var mı?

## Bu denemede olmayanlar

Şekil, seçip taşıma, metin kutusu, yazma penceresi, arama, yer imi, klasörler, sayfa küçük
resimleri. Şifreli PDF açılmaz. PDF'te başka uygulamayla eklenmiş notlar dosyada durur ama
bu sürümde ekranda görünmez.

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
