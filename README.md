# TR Dil Yaması Aracı

Allods Online'ın Rus istemcisini (VK Play ya da Astrum Play) Türkçe metinle oynatan topluluk aracı.

> Topluluk projesidir, resmî bağı yoktur, ticari değildir.
> Bu araç oyunun bir metin dosyasını değiştirir. Oyunda hile koruması vardır; buna izin verildiğine dair güvence yoktur. Kullanma sorumluluğu sana aittir.

## [⬇ Son sürümü indir (TR-Dil-Yamasi-Kur.bat)](https://github.com/mufitk/allods-turkce/releases/latest/download/TR-Dil-Yamasi-Kur.bat)

İnen dosyayı çalıştır; eski sürümün üzerine kurulur. Yeşil "Code" düğmesinden inen zip kurulum dosyası değil, kaynak koddur. [Bütün sürümler ve notlar](https://github.com/mufitk/allods-turkce/releases)

## Kullanım
1. Yukarıdaki bağlantıdan `TR-Dil-Yamasi-Kur.bat` dosyasını indirip çalıştır. Kurulum dosyasını sürüm sayfasından indirir, doğrular ve açar (yönetici izni gerekmez). İstersen `x64-setup.exe` dosyasını doğrudan da indirebilirsin. Dosyalar dijital imzalı olmadığı için Windows açarken uyarı gösterebilir.
2. **TÜRKÇE OYNA**'ya bas. İlk hazırlıkta yaklaşık 50 MB iner.
3. Araç oyunu açar, giriş ekranı yüklenirken Türkçe metni koyar.
4. Oyun kapanınca orijinal dosya geri konur ve araç kendiliğinden kapanır. Araç o sırada kapanmışsa bunu bir sonraki açılışında yapar.

0.3.4 ve sonrasında yeni sürüm çıkınca sağ üstte **Güncelle** düğmesi belirir; tek tıkla iner, doğrulanır ve üzerine kurulur. Daha eski sürümlerin bir kez elle güncellenmesi gerekir.

**"Uygun yedek yok" hatası:** Oyunun metin dosyası başka bir yamayla değiştirilmiş demektir. VK Play / Astrum Play'de oyunun dosyalarını denetlet, sonra yeniden dene.

Ayarlar, yedek ve günlük: `%LOCALAPPDATA%\TR Dil Yamasi Araci`.

## Kaynaklar
- Resmî Türkçe metin: MY.GAMES dağıtım sunucusundan iner, burada paylaşılmaz.
- İngilizce metin: [HerasX/Allods-English](https://github.com/HerasX/Allods-English), burada paylaşılmaz.
- Topluluk çevirisi: [mufitk/allods-turkce](https://github.com/mufitk/allods-turkce).

## Geliştirme
Node.js, Rust (msvc) ve Visual Studio C++ derleme araçları gerekir.

```
npm install
npm run tauri dev
npm test
cd src-tauri && cargo test
npm run tauri build
```

Çevrilmemiş satırları listelemek için (çıktı oyun metni içerir, projeye konmaz):

```
cd src-tauri
cargo run --example indir -- KLASOR
cargo run --example tara -- RESMI_Texts.pak KLASOR/ingilizce_kaynak.pak KLASOR/turkce_kaynak.pak CIKTI.jsonl
```

## Gizlilik
Araç kullanıcıdan veri toplamaz ve hiçbir yere kişisel bilgi göndermez. İnternete yalnızca metin kaynaklarını ve haberleri almak için bağlanır: `github.com`, `raw.githubusercontent.com` (İngilizce metin) ve `gc.my.games` (resmî Türkçe metin). Kendi yeni sürümüne bakmak için `api.github.com` adresine, haber paneli için `allods.ru` (resmî haber listesi) ve `api.mymemory.translated.net` (haber metninin Türkçeye çevirisi) adreslerine de bağlanır; çeviri hizmetine yalnızca herkese açık haber metni gider. Bu sunucular, her indirmede olduğu gibi IP adresini görür. Günlük yalnızca bilgisayarında durur.

## Kaldırma
Windows Ayarlar → Uygulamalar → Yüklü uygulamalar → TR Dil Yaması Aracı → Kaldır. Önce oyunu kapat ve araçta **Orijinale Dön**'e bas.

## Eski yama
Önceki `AllodsTR.bat` sürümü artık geliştirilmiyor. Dosyaları [arsiv/eski-yama](https://github.com/mufitk/allods-turkce/tree/arsiv/eski-yama) dalında duruyor.

## Lisans
[MIT](LICENSE)
