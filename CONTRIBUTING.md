# Penshore'a katkı

Penshore minimal bir PDF okuyucu: PDF'i aç, kalemle üstüne yaz, yazı dosyanın içinde kalsın.
Her değişiklik için sorumuz şu: **okumayı ya da yazmayı daha iyi yapıyor mu?** Yapmıyorsa,
güzel bir fikir olsa bile büyük ihtimalle eklemeyiz.

## Nereden başlamalı

- **Hata buldun:** [Issue aç](../../issues/new/choose), "Hata bildir"i seç.
- **Kalem hissini denedin:** "Kalem denemesi" şablonunu doldur. Şu an en çok buna ihtiyacımız var.
- **Yeni özellik istiyorsun:** Kod yazmadan önce "Özellik öner" ile anlat. Emeğin boşa gitmesin.
- **Küçük düzeltme:** Yazım hatası ya da bariz bir hata için doğrudan pull request açabilirsin.

## Geliştirme ortamı

- Mac ve Xcode. Otomatik derleme Xcode 26 ile yapılıyor.
- En düşük hedef iPadOS 17. Uygulama iPad 6'da (2018) akıcı çalışmalı.
- Dış kütüphane yok. Eklemek istiyorsan önce issue'da konuşalım.

`Penshore.xcodeproj` dosyasını aç, bir iPad simülatörü seç, ⌘R ile çalıştır, ⌘U ile testleri
çalıştır. Gerçek iPad'e kurulum [README](README.md)'de.

Mac'in yoksa forkunda Actions'ı açıp kodu gönder. `Build and test` iş akışı projeyi GitHub'ın
Mac'inde derler ve testleri çalıştırır.

## Kod kuralları

- **Kullanıcının yazısı her şeyden önemli.** Kayıtla ilgili kod yarıda kesilse bile asıl PDF
  bozulmamalı. `InkWriter` ya da `InkSession` değişiyorsa testi de değişmeli.
- **Kalemi bekletme.** Kalem ekrandayken ana iş parçacığında dosya yazma ya da ağır iş yapma.
- Ekranda görünen her metin `en.lproj` ve `tr.lproj` içindeki `Localizable.strings` dosyalarının
  ikisinde de olmalı.
- Simge düğmelerinin erişilebilirlik etiketi olmalı. Testler de düğmeleri bu etiketle buluyor.
- Yorumlar ne yaptığını değil neden yaptığını anlatsın.

## Pull request

1. Repoyu forkla, `main`'den bir dal aç.
2. Bir pull request tek bir iş yapsın.
3. Ne değiştiğini ve neden değiştiğini yaz. Görünüş değiştiyse önce/sonra görüntüsü ekle.
4. Neyle denediğini yaz: simülatör mü, gerçek iPad mi, hangi model, hangi kalem?
5. `Build and test` yeşil olmalı.

README'deki ekran görüntüleri elle değiştirilmez, `Update screenshots` iş akışı üretir.

## Örnek PDF paylaşırken

Issue'lar herkese açık. İçinde kişisel bilgi ya da telifli kitap sayfası olan PDF yükleme.
Hatayı gösteren küçük, boş bir örnek dosya yeterli.
