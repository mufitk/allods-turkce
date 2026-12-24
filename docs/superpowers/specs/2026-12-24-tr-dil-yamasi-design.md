# TR Dil Yaması Aracı: Tasarım

Tarih: 2026-12-24. Durum: tasarım sohbette onaylandı. "Karar (Claude)" ile işaretli satırlar sonradan doldurulan ayrıntılardır; değiştirilebilir.

## Amaç
Rus Allods istemcisini Türkçe metinle oynatan, sıfırdan yazılmış, özgün görünümlü bir masaüstü aracı. Resmî görsel kullanmayarak telif ve marka riskini azaltır.

## Hedefler
- Tek ana düğme: **TÜRKÇE OYNA**. Yedek alır, doğrular, paketi hazırlar, oyunu açtırır, metni doğru anda değiştirir.
- Her adım ve her hata ekranda anlaşılır Türkçeyle görünür.
- Oyunun asıl dosyası hiçbir durumda kaybolmaz.
- Karanlık astral-steampunk görünüm, hareketli amblem.
- Son harita (Quator) dahil bütün görev metinleri Türkçe.
- Zırh türleri: Kumaş zırh, Deri zırh, Plaka zırh.
- Oyun güncellenince satır numaraları kaysa da eski çeviriler bağlanır: bağlantılar gösterdikleri satırın düz metniyle eşleştirilir. Çevirisi olmayan yeni satır İngilizce kalır.

## Kapsam dışı (ilk sürüm)
Addon kurma, İngilizce/Rusça seçimi, kendini güncelleme, imzalı kurulum, yayınlama.

## Olmaması gerekenler
- Resmî logo, oyundan çıkarılmış görsel, resmî launcher'a benzeyen çerçeve.
- Oyun metni içeren dosyanın projeye ya da kurulum paketine girmesi.
- Doğrulanmış yedek olmadan oyun dosyasına yazmak.
- Oyunun sürecine müdahale (bellek okuma/yazma, kod ekleme).
- Eski launcher'dan kod ya da tasarım taşımak. Yalnızca oyunun dosya biçimi bilgisi ve kullanıcının çeviri verisi alınır.

## İsim ve metin
- Ürün adı: **TR Dil Yaması Aracı**.
- Alt satır: "Topluluk projesidir, resmî bağı yoktur, ticari değildir. Allods Online Rus istemcisiyle uyumludur."
- Risk uyarısı (ilk açılışta onaylanır, Ayarlar'da durur): "Bu araç oyunun bir metin dosyasını değiştirir. Oyunda hile koruması vardır; buna izin verildiğine dair güvence yoktur. Kullanma sorumluluğu sana aittir."

## Ekran
1120x630, çerçevesiz pencere. Zemin, proje sahibinin verdiği tasarım görselidir (`src/varlik/arka.webp`): astral boşluk, uçan adalar, gemiler, pirinç çerçeve. Oyunun adı ve logosu yoktur; logonun yerinde madalyon durur. Yazılar ve düğmeler görselin üstüne gerçek öğe olarak konur: durum paneli, ilerleme çubuğu, TÜRKÇE OYNA, Orijinale Dön, Günlük, Oyun Klasörü, Ayarlar.

## Hareket
Az ve yalnızca ışıkta: madalyon nabzı, birkaç yıldız, çubuğun dolması. Pencere gizliyken durur, "hareketi azalt" ayarına uyar.

## Akış
1. Oyun açıksa dur.
2. Oyun klasörünü ve launcher'ı (Astrum Play / VK Play) bul; bulunamazsa sor.
3. Oyundaki `data\Packs\Texts.pak` resmîyse yedekle. Değilse ve sağlam yedek varsa yedeği geri koy. İkisi de yoksa dur ve oyun dosyalarını denetletmesini söyle.
4. Kaynak metinleri indir, Türkçe paketi üret. Girdiler değişmediyse atla.
5. Oyunu launcher adresiyle aç; 15 dakikaya kadar bekle.
6. Oyun giriş ekranı dosyasını (`AstralIsle*.pak`) açınca `Texts.pak` içeriğini Türkçesiyle değiştir.
7. Oyun kapanınca asıl dosyayı geri koy. Araç kapanmışsa bir sonraki açılışta geri koyar. **Karar (Claude).**

## Kaynaklar
| Ne | Nereden | Doğrulama |
|---|---|---|
| Resmî Türkçe metin | MY.GAMES dağıtım sunucusu (yalnızca http) | Dosya açılıp Türkçe tablo okunur |
| İngilizce metin | HerasX/Allods-English `version.json` | `pak_sha256` |
| Topluluk çevirisi | `ek_ceviriler.txt`, `korunan_adlar.txt` (pakete gömülü) | Derleme anında |

Ek çeviriler `examples/tara.rs` ile bulunur: oyun dosyasını tarar, eksik satırları anahtarıyla döker. Adlar için ölçüt önce eldeki paket, sonra AllodsWiki'dir (`https://api.allodswiki.ru/api/v2/public`, POST + `X-Site: tr.allodswiki.ru`). `<m>`/`<f>` etiketleri yalnızca o cinsiyette görünür; çeviride içleri boş bırakılır.

24 Aralık 2026 güncellemesinde ölçüm: 264.605 / 271.053 satır Türkçe. Kalanların 4.377'si bilerek İngilizce (yetenek adları), çoğu diğer kalan satır kişi ve eşya adı ya da geliştirici notu.

İndirme başarısızsa eldeki geçerli kopya kullanılır. Türkçe metin sunucusu şifresiz olduğundan o dosyanın kaynağı kanıtlanamaz; yalnızca metin tablosu olarak okunur, asla çalıştırılmaz.

## Veri yeri
`%LOCALAPPDATA%\TR Dil Yamasi Araci\`: `ayar.json`, `gunluk.txt`, `yedek\`, `paket\`. Günlüğe kullanıcı adı içeren yol yazılmaz. **Karar (Claude).**

## Yaklaşımlar
1. **Tauri + React, sıfırdan (seçilen):** modern arayüz, küçük kurulum; Rust ve derleme araçları gerekir, dosya işlemleri yeniden yazılır.
2. Mevcut launcher'ı yenilemek: en az iş; kullanıcı sıfırdan başlamak istedi.
3. Electron: Rust gerekmez; kurulum çok daha büyük.

## Yapana bırakılan
Çizimlerin ayrıntısı, bileşen içi düzen, renklerin ince ayarı (temel: `#0B0E1F` zemin, `#C9A24B` pirinç, `#5FD4E0` kristal).
