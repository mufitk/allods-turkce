# Allods Türkçe

Allods Online'ın Rus istemcisini (Astrum Play veya VK Play) Türkçe oynamak için başlatıcı.

- Oyun metninin yaklaşık **%90'ı Türkçe**, kalanı İngilizce olur.
- **Kendini günceller:** her açılışta yeni sürüm var mı diye bakar.

> Bu, oyuncuların hazırladığı resmi olmayan bir araçtır; oyunun yapımcısı ve yayıncılarıyla bağlantısı yoktur.
> Oyunun bir metin dosyasını değiştirir. Oyunda hile koruması vardır ve bu tür değişikliklere izin verildiğine dair
> bir güvence yoktur. **Kullanmanın sorumluluğu sana aittir.**

## Gerekenler

1. Windows 10 veya 11
2. **Astrum Play** veya **VK Play** ile kurulmuş Rus Allods istemcisi (Аллоды Онлайн)
3. İnternet bağlantısı (ilk kurulum ve güncellemeler için)

**Türk Allods istemcisini kurman gerekmez.** Resmî Türkçe metin (34 MB) ilk açılışta MY.GAMES'in herkese açık dağıtım
sunucusundan doğrudan bilgisayarına indirilir; burada oyuna ait metin dosyası paylaşılmaz.

## Kurulum

**En kolayı:** [AllodsTrium.exe](https://github.com/mufitk/allods-turkce/raw/main/AllodsTrium.exe) dosyasını indirip çalıştır. Kendiliğinden kurulur (`%LOCALAPPDATA%\Allods Trium`), masaüstüne ve Başlat menüsüne **Allods Trium** kısayolu koyar ve pencereyi açar.

Elle kurmak istersen:

1. [ZIP dosyasını indir](https://github.com/mufitk/allods-turkce/archive/refs/heads/main.zip) ve bir klasöre çıkar.
2. Oyunu Astrum Play'den (veya VK Play'den) bir kez normal şekilde aç ve kapat.
3. **`Turkce Oyna.bat`** dosyasını çalıştır. İlk açılış bir iki dakika sürer; sonrakiler hızlıdır.
4. Masaüstüne **Allods Turkce** kısayolu konur. Bundan sonra oyunu oradan aç ve pencere kendiliğinden kapanana kadar bekle.

Açılışta Allods temalı bir pencere çıkar: **Türkçe**, **English** ya da **Русский** düğmesi dili seçer ve pencerenin kendi dilini de o dile çevirir; oyun ancak **Oyunu başlat** düğmesine basınca açılır. Son seçimin hatırlanır.
Rusça seçilince oyuna dokunulmaz, oyun olduğu gibi açılır. Pencereyi atlamak için `Turkce Oyna.bat tr`, `en` ya da `ru` yazarak çalıştırabilirsin.

### Dile göre addonlar

Önce `multilang.bat` (ya da `Turkce Oyna.bat`) çalıştırılır; açılan pencerede **Addonları kur...** düğmesi her dil için bir klasör göstermeni ister
(varsayılan: bu klasördeki `addons-tr`, `addons-en`, `addons-ru`; istediğin başka bir klasörü de seçebilirsin). Addonlarını (`.pak` dosyası ya da klasör)
o dilin klasörüne koy; pencerede kurulmasını istemediklerinin işaretini kaldır. Oyunu o dilde açınca işaretli addonlar kurulur, oyundaki aynı adlı addonlar
önce `yedek\addonlar_en` içine alınır. Başka dile geçince kurulanlar kaldırılıp yedekler geri konur. Klasörde olmayan addonlara dokunulmaz,
addonlara yalnızca oyun kapalıyken dokunulur. Ayar `cikti\addon_ayar.json` dosyasında durur. (Eski sürümdeki `addonlar\tr`, `addons-tr` boşsa kullanılmaya devam eder.)
Bir addon oyundakinden farklı bir adla geliyorsa (ör. BigBoyTR, BigBoy'un yerine) o dilin klasörüne `yerine.json` yaz:
`{"BigBoyTR": ["BigBoy"], "Pathfinder": ["Cartographer", "Chester"]}`. Listedeki oyun addonları yedeğe alınıp kaldırılır, diğer dillerde geri konur.

Bazı addonların ayar dosyası oyun diline bağlıdır (ör. CoolBuffs ve BuffAnnounce'taki buff adları). Dil değişince bu ayarlar da değişir:
çıkılan dilin `data\Mods\Configs\<Addon>\user.cfg` dosyası `yedek\ayarlar\<dil>` içine alınır, girilen dilin kayıtlı ayarı varsa geri konur,
yoksa mevcut ayara dokunulmaz. Hangi addonların izleneceği `cikti\addon_ayar.json` içindeki `"ayarlar": ["CoolBuffs","BuffAnnounce"]` satırıyla değişir.
`Personal\user.cfg` dosyasına dokunulmaz. Ayar dosyaları hesap bilgisi içerebilir, bu yüzden yalnızca `yedek\` altında durur ve paylaşılmaz.

### Astrum Play ve VK Play

İkisi de desteklenir. Hangisi kuruluysa o kullanılır; ikisi de kuruluysa oyunu kurmuş olan seçilir. Seçilen program
açılış penceresinde yazar. Değiştirmek için `cikti\baslatici.txt` dosyasına `astrum` veya `vk` yaz.

## Güncellemeler

Her açılışta şunlar denetlenir:

| Ne değişti | Ne olur |
|---|---|
| Allods Turkce (bu araç ve çeviriler) | Yeni dosyalar buradan indirilir |
| Resmî Türkçe metin | Araç yeni metne göre hazırlanınca MY.GAMES sunucusundan yeniden indirilir |
| İngilizce kaynak metin (HerasX) | HerasX'in sayfasından indirilir, Türkçe metin paketi yeniden üretilir |
| Oyunun kendisi | Oyunun asıl metin dosyası (Texts.pak) yedeklenir, Türkçe metin paketi yeni sürüme göre yeniden üretilir. Yeni eklenen satırlar, çevirisi yayımlanana kadar Rusça kalabilir |

İnternet yoksa eldeki sürümle devam edilir.

### Açılış penceresindeki adlar

Pencere Türkçe harf kullanmaz (ğ yerine g, ş yerine s gibi). Gördüğün adlar şunları anlatır:

| Pencerede | Anlamı |
|---|---|
| Allods Turkce | Bu araç; masaüstü kısayolunun adı da budur |
| Oyunun asil metin dosyasi (Texts.pak) | Oyunun kendi Rusça metin dosyası; araç bunun yedeğini alır ve oyun kapanınca geri koyar |
| Resmi Turkce metin | MY.GAMES'in Türk sunucusundaki resmî Türkçe çeviri |
| Ingilizce kaynak metin (HerasX) | Türkçesi olmayan satırlar için kullanılan İngilizce metin |
| Turkce metin paketi | Bu üçünden üretilen ve giriş ekranında oyuna verilen dosya |
| Allods (AOgame) | Oyunun kendisi; Görev Yöneticisi'nde AOgame adıyla görünür |

## Bilinen sınırlar

- Oyunun yazı tipinde **ğ, ş, İ** yok; yerlerine g, s, I kullanılır.
- Buff, yetenek, pet, bölge ve boss adlarının bir kısmı bilerek İngilizcedir: addonlar bunları adıyla tanır.
- RuSearch ile müzayede araması Türkçe eşya adlarını tanımaz; eşyanın İngilizce adını yaz.
- Türkçe metinler eski bir sürümden geldiği için bazı satırlar güncel oyunla tam uyuşmayabilir.

## Sorun giderme

- **"Oyundaki metin dosyasi baska bir yamayla degistirilmis":** Astrum Play veya VK Play'de oyunun dosyalarını denetlet, sonra yeniden dene.
- **"Turkce metin uygulanamadi":** Oyunu kapatıp kısayoldan yeniden aç.
- **"Astrum Play veya VK Play bulunamadi":** Birini kur, oyunu oradan bir kez aç ve kapat, sonra yeniden dene.
- **"Rus Allods (Astrum Play / VK Play) bulunamadi":** Sorulduğunda klasörünü yapıştır. Değiştirmek için `cikti\oyun_klasoru.txt` dosyasını sil.
- **"Resmi Turkce metin indirilemedi":** İnternet bağlantını denetleyip yeniden dene. Türk istemcisi kuruluysa klasörünü de yapıştırabilirsin.
- **"Allods (AOgame) zaten acik":** Oyunu kapat; açık kalmışsa Görev Yöneticisi'nde AOgame'i kapat, sonra kısayoldan yeniden aç.
- Ayrıntılar `cikti\gunluk.txt` dosyasındadır. Paylaşmadan önce içinde kişisel klasör adı olup olmadığına bak.

## Çeviriye katkı

Yanlış veya eksik bir çeviri görürsen ekran görüntüsüyle birlikte [buradan bildir](https://github.com/mufitk/allods-turkce/issues/new) (ücretsiz GitHub hesabı gerekir). Bazı oyun adları, addonlar bozulmasın diye bilerek İngilizce bırakılmıştır.

## Teşekkür

- [HerasX / Allods-English](https://github.com/HerasX/Allods-English): tam İngilizce metin ve metni giriş ekranında uygulama yöntemi.
  Kaynak metin çalışma sırasında oradan indirilir; burada kopyası yoktur.

Resmî Türkçede hiç olmayan bazı yeni yazılar (sınıfların yetenek açıklamaları ve yetenek penceresi) `veri\ek_ceviriler.txt` ile
Türkçeye çevrilir. Yetenek ve etki adlarının bir kısmı bilerek İngilizcedir: addonlar onları adından tanır.

Araç ve çeviriler [MIT lisansı](LICENSE) ile paylaşılır. Oyun, metinleri ve adları sahiplerine aittir.
