# Allods Türkçe

Allods Online'ın Rus istemcisini (Astrum Play veya VK Play) Türkçe oynamak için başlatıcı ve addon çevirileri.

- Oyun metninin yaklaşık **%80'i Türkçe**, kalanı İngilizce olur.
- Kurulu addonların ayar pencereleri de Türkçeye çevrilebilir (isteğe bağlı).
- **Kendini günceller:** her açılışta yeni sürüm var mı diye bakar.

> Bu, oyuncuların hazırladığı resmi olmayan bir araçtır; oyunun yapımcısı ve yayıncılarıyla bağlantısı yoktur.
> Oyunun bir metin dosyasını değiştirir. Oyunda hile koruması vardır ve bu tür değişikliklere izin verildiğine dair
> bir güvence yoktur. **Kullanmanın sorumluluğu sana aittir.**

## Gerekenler

1. Windows 10 veya 11
2. **Astrum Play** veya **VK Play** ile kurulmuş Rus Allods istemcisi (Аллоды Онлайн)
3. İnternet bağlantısı (ilk kurulum ve güncellemeler için)

**Türk Allods istemcisini kurman gerekmez.** Resmî Türkçe metin (7 MB) ilk açılışta MY.GAMES'in herkese açık dağıtım
sunucusundan doğrudan bilgisayarına indirilir; burada oyuna ait metin dosyası paylaşılmaz.

## Kurulum

1. [ZIP dosyasını indir](https://github.com/mufitk/allods-turkce/archive/refs/heads/main.zip) ve bir klasöre çıkar.
2. Oyunu Astrum Play'den (veya VK Play'den) bir kez normal şekilde aç ve kapat.
3. **`Turkce Oyna.bat`** dosyasını çalıştır. İlk açılış bir iki dakika sürer; sonrakiler hızlıdır.
4. Masaüstüne **Allods Turkce** kısayolu konur. Bundan sonra oyunu oradan aç ve pencere kendiliğinden kapanana kadar bekle.

Rusça oynamak için oyunu doğrudan Astrum Play'den (veya VK Play'den) aç.

### Astrum Play ve VK Play

İkisi de desteklenir. Hangisi kuruluysa o kullanılır; ikisi de kuruluysa oyunu kurmuş olan seçilir. Seçilen program
açılış penceresinde yazar. Değiştirmek için `cikti\baslatici.txt` dosyasına `astrum` veya `vk` yaz.

### Addonlar (isteğe bağlı)

`Turkce Oyna.bat` ilk açılışta addonların da Türkçe olmasını isteyip istemediğini sorar. Evet dersen kurulu addonlarının
yazıları Türkçe olur ve her açılışta güncel tutulur. Değişen her dosya önce yedeklenir. Sonradan karar değiştirirsen oyun
kapalıyken **`Turkce Addonlari Kur.bat`** dosyasını çalıştır. Eski haline döndürmek için **`Turkce Addonlari Geri Al.bat`** dosyasını kullan.

Desteklenenler: Universe, BuffAnnounce, CoolBuffs, Cartographer, BardDrive, DemoShowCustomDD, AddonsTools, SaveRaid,
LabMap, FavoriteTeleports, PetsSearch2, Chests, RuSearch.

[Universe](https://github.com/OLDodin/Universe) (OLDodin) ve [ShowCustomDD](https://github.com/lightSoulDev/ShowCustomDD)
(lightSoulDev) MIT lisansıyla paylaşıldığı için pakettedir; sende yoksa kurulur, varsa üstüne yazılmaz. Diğer addonların
dağıtım izni belli olmadığı için yalnızca çevirileri buradadır, kendilerini yazarlarının sayfalarından kurman gerekir
(çoğu [alloder.pro](https://alloder.pro/files/) üzerindedir).

## Güncellemeler

Her açılışta şunlar denetlenir:

| Ne değişti | Ne olur |
|---|---|
| Bu araç veya addon çevirileri | Yeni dosyalar buradan indirilir |
| Resmî Türkçe metin | Araç yeni metne göre hazırlanınca MY.GAMES sunucusundan yeniden indirilir |
| Kaynak metin | HerasX'in sayfasından indirilir, Türkçe paket yeniden üretilir |
| Oyunun kendisi | Yeni resmi dosya yedeklenir, Türkçe paket yeni sürüme göre yeniden üretilir. Yeni eklenen satırlar, çevirisi yayımlanana kadar Rusça kalabilir |

İnternet yoksa eldeki sürümle devam edilir.

## Bilinen sınırlar

- Oyunun yazı tipinde **ğ, ş, İ** yok; yerlerine g, s, I kullanılır. Bazı addonlarda ç, ö, ü, ı da yazılamaz.
- Buff, yetenek, pet, bölge ve boss adlarının bir kısmı bilerek İngilizcedir: addonlar bunları adıyla tanır.
- RuSearch ile müzayede araması Türkçe eşya adlarını tanımaz; eşyanın İngilizce adını yaz.
- Türkçe metinler eski bir sürümden geldiği için bazı satırlar güncel oyunla tam uyuşmayabilir.

## Sorun giderme

- **"Metin dosyası başka bir yamayla değiştirilmiş":** Astrum Play veya VK Play'de oyunun dosyalarını denetlet, sonra yeniden dene.
- **"Türkçe metin uygulanamadı":** Oyunu kapatıp kısayoldan yeniden aç.
- **"Astrum Play veya VK Play bulunamadı":** Birini kur, oyunu oradan bir kez aç ve kapat, sonra yeniden dene.
- **Oyun bulunamadı:** Sorulduğunda klasörünü yapıştır. Değiştirmek için `cikti\oyun_klasoru.txt` dosyasını sil.
- **Türkçe metin indirilemedi:** İnternet bağlantını denetleyip yeniden dene. Türk istemcisi kuruluysa klasörünü de yapıştırabilirsin.
- Ayrıntılar `cikti\gunluk.txt` dosyasındadır. Paylaşmadan önce içinde kişisel klasör adı olup olmadığına bak.

## Çeviriye katkı

Addon çevirileri [`veri/addon_cevirileri.txt`](veri/addon_cevirileri.txt) dosyasındadır; her satır `anahtar|Türkçe metin` biçimindedir.
Harfleri normal yaz, dönüşümü araç yapar. İngilizce kalması gereken oyun adları `veri/korunan_adlar.txt` dosyasındadır.

Yayımlayan için: `veri/depo.txt` dosyasına `kullanici/depo` yaz. Her değişiklikten sonra `src/Surum-Hazirla.ps1` dosyasını
çalıştır ve `surum.json` ile birlikte `main` dalına yükle. Kullanıcılar yeni sürümü bu dosyadan anlar.

## Teşekkür

- [HerasX / Allods-English](https://github.com/HerasX/Allods-English): tam İngilizce metin ve metni giriş ekranında uygulama yöntemi.
  Kaynak metin çalışma sırasında oradan indirilir; burada kopyası yoktur.
- Addonların yazarlarına.

Resmî Türkçede hiç olmayan bazı yeni yazılar (sınıfların yetenek açıklamaları ve yetenek penceresi) `veri\ek_ceviriler.txt` ile
Türkçeye çevrilir. Yetenek ve etki adlarının bir kısmı bilerek İngilizcedir: addonlar onları adından tanır.

Araç ve çeviriler [MIT lisansı](LICENSE) ile paylaşılır. `addonlar` klasöründeki addonların lisansı kendi zip dosyalarının içindedir. Oyun, metinleri ve adları sahiplerine aittir.
