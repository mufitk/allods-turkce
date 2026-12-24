# TR Dil Yaması Aracı Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Rus Allods istemcisini Türkçe metinle başlatan, özgün görünümlü bir Windows aracı.

**Architecture:** Rust tarafı bütün dosya, ağ ve süreç işlerini yapar; her modül Tauri'den bağımsız test edilir. `flow.rs` adımları sırayla yürütür ve `durum` olayı yayar. React arayüzü yalnızca bu olayları çizer.

**Tech Stack:** Tauri 2, Rust (stable, msvc), React + TypeScript, Vite, Vitest. Rust kutuları: `zip`, `flate2`, `sha2`, `regex`, `serde`, `serde_json`, `ureq`, `windows`, `thiserror`, `tempfile` (test).

**Spec:** `docs/superpowers/specs/2026-12-24-tr-dil-yamasi-design.md`

## Global Constraints
- Ürün adı tam olarak "TR Dil Yaması Aracı". Oyunun adı yalnızca feragatname/uyumluluk satırında.
- Resmî logo, oyun görseli, oyun metni içeren dosya projeye girmez. Her görsel `ASSETS.md`'de.
- Doğrulanmış yedek yoksa oyun dosyasına yazılmaz.
- Oyunun sürecine dokunulmaz; yalnızca süreç listesi ve dosya kullanım sorgusu.
- `D:\allods tr proje` yalnızca okunur. Oradan yalnızca `veri\ek_ceviriler.txt` ve `veri\korunan_adlar.txt` kopyalanır.
- Testler gerçek oyun klasörüne yazmaz. Gerçek dosya isteyen testler `#[ignore]` olur, dosyayı önce geçici klasöre kopyalar.
- Arayüz metinleri doğru Türkçe harflerle yazılır.
- Pencere 760×560. Renkler `#0B0E1F`, `#C9A24B`, `#5FD4E0`.

## Review Focus
1. Araç, metin değişmişken kapanır ya da bilgisayar yeniden başlar: sonraki açılışta asıl dosya geri gelir (Görev 3).
2. Oyun güncellenmiş, yedek eski sürümden: yeni resmî dosya yedeğin yerini alır, eski yedek asla yeni oyuna konmaz (Görev 3).
3. İndirme yarıda kesilir ya da sunucu hata sayfası döndürür: eldeki geçerli kopya bozulmaz (Görev 4).
4. Oyun yolu Kiril harfli ve boşluklu (`Аллоды Онлайн`): her adım çalışır (Görev 5).
5. Oyuncu düğmeye iki kez basar: ikinci akış başlamaz (Görev 7).

## Dosyalar
```
src-tauri/src/  pak.rs translate.rs backup.rs sources.rs game.rs watch.rs flow.rs config.rs lib.rs main.rs
src-tauri/veri/ ek_ceviriler.txt korunan_adlar.txt
src/            App.tsx durum.ts components/{Amblem,Sahne,Adimlar,Ayarlar,Uyari}.tsx stil.css
ASSETS.md README.md
```

---

### Task 1: İskelet ve metin paketi (`pak.rs`)
**Files:** Create: Tauri 2 react-ts iskeleti, `.gitignore` (`node_modules`, `target`, `dist`, `*.pak`), `src-tauri/src/pak.rs` (testler aynı dosyada).

**Interfaces — Produces:**
- `const EN: &str = "Bin/pack.eng_eu.loc"; RU = "Bin/pack.rus.loc"; TR = "Bin/pack.tr.loc"`
- `struct Table { signature:[u8;8], version:[u8;4], prefix:[u8;16], lines:Vec<String> }`, `Table::parse(&[u8])->Result<Table,PakError>`, `Table::to_bytes(&self,&[String])->Vec<u8>`
- `read_entries(&Path)->Result<Vec<(String,Vec<u8>)>,PakError>` (sıra korunur), `read_lines(&Path,&str)->Result<Vec<String>,PakError>`, `write_stored(&Path,&[(String,Vec<u8>)])->Result<(),PakError>`, `is_official(&Path)->bool`, `has_words(&str)->bool`, `compress(&[u8])->Vec<u8>`

Biçim (küçük uçlu, sayılar 8 bayt): imza(8), sayı×2, `sayı` adet [UTF-16 birim uzunluğu, metin alanındaki konum], sürüm(4), alan boyutu, alan. Alan 16 baytlık önekle başlar; metinler UTF-16LE + `\0`, 8 bayta tamamlanır; aynı metin bir kez yazılır, boş metnin konumu 0'dır. Girdi 0x78 ile başlıyorsa zlib'dir. Zip girdileri sıkıştırılmadan (stored) yazılır.

- [ ] **Step 1:** `git init`, iskeleti kur, `npm run tauri build -- --debug` ile boş pencerenin derlendiğini gör.
- [ ] **Step 2: Başarısız testler**
```rust
assert_eq!(Table::parse(&t.to_bytes(&satirlar))?.lines, satirlar); // ["", "Merhaba", "ğüşİ", "Merhaba", "a\r\nb"]
assert!(Table::parse(&bytes[..20]).is_err());        // kesik dosya: panik yok
assert!(Table::parse(&konumu_asan).is_err());        // sınır dışı konum: panik yok
assert_eq!(zip_girdisi.compression(), CompressionMethod::Stored);
assert!(is_official(&kiril_pak)); assert!(!is_official(&turkce_pak)); assert!(!is_official(&bozuk));
```
`is_official`: harf içeren ilk 5000 RU satırının yarıdan fazlası Kiril harflidir (U+0400–04FF).
- [ ] **Step 3:** `cargo test pak` → derlenmez/başarısız.
- [ ] **Step 4:** Uygula; bütün dilim erişimleri denetimli.
- [ ] **Step 5:** `cargo test pak` → geçer.
- [ ] **Step 6:** `#[ignore] gercek_dosya_gidis_donus`: `TRDY_PAK` yolundaki dosyayı geçici klasöre kopyala, oku-yaz-oku; satırlar aynı. `cargo test -- --ignored gercek_dosya` → geçer.
- [ ] **Step 7:** Commit `metin paketi okuma ve yazma`.

### Task 2: Türkçe paket üretimi (`translate.rs`)
**Interfaces — Consumes:** Task 1. **Produces:**
- `struct Inputs<'a> { official:&'a Path, english:&'a Path, turkish:&'a Path, own:&'a str, protected:&'a str, keep_letters:bool }`
- `struct Report { total:usize, translated:usize }`
- `build(&Inputs, out:&Path)->Result<Report,TranslateError>`; `fingerprint(&str)->String`; `fill(template:&str, source:&str, keep:bool)->Option<String>`; `game_letters(&str)->String`

Kurallar, sırayla:
1. **İngilizce hizalama:** resmî RU satırları kaynak RU ile aynıysa kaynak EN doğrudan alınır. Değilse aynı RU metni aranır, birden çoksa beklenen konuma en yakını seçilir; bulunmazsa oyunun kendi EN satırı kalır.
2. **Resmî Türkçe:** EN satırı Türk paketindeki EN ile birebir, yoksa sadeleştirilmiş (etiketsiz, tek boşluklu, küçük harf) eşleşirse Türkçesi alınır. Biçim etiketleri (`html p br header body`) dışındaki etiketler ve sayılar aynı değilse alınmaz. `# placeholder` atlanır.
3. **Korunan adlar:** 400 karakteri geçmeyen ve sade hâli listede olan, `rhythm:` ile başlayan ya da "stop searching for a group and go there immediately", "are you ready to go there", "are you ready to queue up" içeren satır İngilizce kalır.
4. **Topluluk çevirisi:** `!parmakizi|` yanlış resmî satırı düzeltir (anahtar: EN + `\n` + RU + `\n` + `game_letters`(mevcut Türkçe, yoksa boş); 1500 karakterden uzun EN atlanır). `parmakizi|` Türkçesi olmayan EN satırına, `Rparmakizi|` RU satırına bağlıdır; R, Türkçesi olmayan ya da EN ile aynı kalan satıra uygulanır.
5. **Yazma:** Türkçe satırdaki `href`/`id` değerleri EN satırından alınır; sayıları farklıysa EN kalır. Türkçe tablo RU girdisine, resmî RU tablosu EN girdisine yazılır.

Parmak izi: `\r` atılmış UTF-8 metnin SHA-256'sının ilk 8 baytı, büyük harf onaltılık. `{n}` kaynak satırın n. etiketidir; her etiket tam bir kez kullanılmalıdır. `\n` kaynakta CRLF varsa CRLF olur.

- [ ] **Step 1: Başarısız testler**
```rust
assert_eq!(game_letters("ğĞşŞİı"), "gGsSIı");
assert_eq!(fingerprint("a\r\nb"), fingerprint("a\nb")); assert_eq!(fingerprint("x").len(), 16);
assert_eq!(fill("{1}Evet{2}", "<b>Yes</b>", true).as_deref(), Some("<b>Evet</b>"));
assert_eq!(fill("{1}Evet", "<b>Yes</b>", true), None);
```
Küçük yapay paketlerle birer test: `kayan_rusca_hizalanir`, `sayisi_degisen_resmi_ceviri_alinmaz`, `korunan_ad_ingilizce_kalir`, `yanlis_satir_duzeltilir`, `rusca_satira_bagli_ceviri`, `baglanti_sayisi_farkliysa_ingilizce_kalir`, `rusca_tablo_ingilizce_girdisine_tasinir`.
- [ ] **Step 2:** `cargo test translate` → başarısız. **Step 3:** Uygula. **Step 4:** → geçer.
- [ ] **Step 5:** İki veri dosyasını `src-tauri/veri/` içine kopyala; `include_str!` ile göm.
- [ ] **Step 6:** Commit `Türkçe paket üretimi`.

### Task 3: Yedek ve geri yükleme (`backup.rs`)
**Interfaces — Produces:** `sha256_file(&Path)->io::Result<String>`; `struct Backup{dir:PathBuf}`; `Backup::verify(&self)->bool`; `Backup::ensure(&self, game_pak:&Path)->Result<BackupState,BackupError>`; `enum BackupState{Created,Refreshed,Current,Restored}`; `Backup::restore(&self, game_pak:&Path)->Result<(),BackupError>`; `BackupError::{Locked{file:String}, NoCleanCopy, Io}`.

Yedek `Texts.pak` + `yedek.json` (`sha256`, `boyut`). Yazma: aynı klasörde geçici dosya, özet denetimi, yeniden adlandırma. `Locked` Windows hata 32/33'tür.

- [ ] **Step 1: Başarısız testler**
```rust
// resmî dosya, yedek yok -> Created, verify() true
// değişmiş dosya + sağlam yedek -> Restored, oyundaki dosya yedekle aynı      (Review Focus 1)
// yeni resmî dosya + eski yedek -> Refreshed, oyundaki dosyaya dokunulmaz     (Review Focus 2)
// değişmiş dosya + bozuk yedek -> Err(NoCleanCopy), oyundaki dosyaya dokunulmaz
// paylaşımsız açılmış dosya -> Err(Locked{file:"Texts.pak"})
```
- [ ] **Step 2:** başarısız gör. **Step 3:** Uygula. **Step 4:** `cargo test backup` → geçer. **Step 5:** Commit `yedek ve geri yükleme`.

### Task 4: Ayar ve kaynak indirme (`config.rs`, `sources.rs`)
**Interfaces — Produces:**
- `struct Config{oyun_klasoru:Option<PathBuf>, baslatici:Option<Launcher>, harfleri_koru:bool, uyari_onaylandi:bool}`, `Config::load(&Path)` (bozuksa varsayılan), `save`
- `trait Fetch{fn text(&self,url:&str)->Result<String,SourceError>; fn file(&self,url:&str,to:&Path)->Result<(),SourceError>;}`
- `struct Sources{turkish:PathBuf, english:PathBuf}`; `update(dir:&Path, f:&dyn Fetch)->Result<Sources,SourceError>`

Adresler:
- İngilizce: `https://raw.githubusercontent.com/HerasX/Allods-English/main/version.json` → `pak_url` (`https://github.com/HerasX/Allods-English/` ile başlamalı), `pak_sha256`.
- Türkçe sürüm listesi: `https://static.gc.my.games/torrents/patches/allodstr0.xml`, `allodstrdistrib(\d+)\.torrent`, en büyükten küçüğe. Dosya: `http://{master|source}.pkg.gc.my.games/packages/allodstrdistrib{n}/data/Packs/Texts.pak`. Günde en çok bir denetim.

- [ ] **Step 1: Sahte `Fetch` ile başarısız testler:** `ozet_tutmazsa_eski_kopya_kalir`, `html_donerse_eski_kopya_kalir`, `yarim_dosya_silinir` (Review Focus 3), `yabanci_adres_reddedilir`, `internet_yok_eldeki_kullanilir`, `internet_yok_kopya_yok_hata`, `master_olmazsa_source`, `bozuk_ayar_varsayilan_olur`.
- [ ] **Step 2:** başarısız gör. **Step 3:** Uygula; geçici dosyaya indir, doğrula, sonra taşı. **Step 4:** `cargo test sources config` ayrı ayrı → geçer. **Step 5:** Commit `kaynak indirme ve ayarlar`.

### Task 5: Oyunu bulma ve başlatma (`game.rs`)
**Interfaces — Produces:** `enum Launcher{Astrum,Vk}`; `find_game(cfg:&Config, installed:&[PathBuf], drives:&[PathBuf])->Option<PathBuf>`; `installed_locations()->Vec<PathBuf>`; `find_launchers()->Vec<(Launcher,String)>`; `launch(uri:&str)->Result<(),GameError>`; `is_game_dir(&Path)->bool`.

Oyun klasörü `data\Packs\Texts.pak` içerir. Kayıt defterinde (HKCU, HKLM, WOW6432Node `Uninstall`) `DisplayName` = `Аллоды Онлайн`. Sonra her diskte `VK Play`, `VKPlay`, `Astrum Play`, `AstrumPlay`, `Games\VK Play`, `Games\Astrum Play`, `Games` altında `Аллоды Онлайн`. Launcher: `HKCR\{mailrugames,vkplay,astrumplay}\shell\open\command`; exe adı `Astrum` ile başlıyorsa Astrum, değilse VK. Adres: `{şema}://play/0.359`. Yalnızca bu üç şema açılır.

- [ ] **Step 1: Başarısız testler:** `kiril_ve_bosluklu_yol_bulunur` (Review Focus 4), `ayardaki_klasor_once_gelir`, `silinmis_ayar_klasoru_yok_sayilir`, `launch_baska_semayi_reddeder`.
- [ ] **Step 2–4:** başarısız gör, uygula, `cargo test game` → geçer. **Step 5:** Commit `oyunu bulma ve başlatma`.

### Task 6: Dosya izleme ve değiştirme (`watch.rs`)
**Interfaces — Produces:** `game_pids()->Vec<u32>` (`AOgame.exe`); `users_of(&Path)->Option<Vec<u32>>`; `overwrite(&Path,&[u8])->io::Result<()>`.

`users_of`: `FILE_READ_ATTRIBUTES` ve tam paylaşımla aç, `NtQueryInformationFile` sınıf 47 (`FileProcessIdsUsingFileInformation`); sorgu çalışmazsa `None`. `overwrite`: var olan dosyayı `FILE_SHARE_READ|WRITE` ile aç, boyutu sıfırla, yaz, `sync_all`.

- [ ] **Step 1: Başarısız testler:** test süreci dosyayı açıkken `users_of` kendi kimliğini içerir, kapatınca içermez; `overwrite` okuma için açık dosyayı değiştirir ve kısa içerikte artık kalmaz.
- [ ] **Step 2–4:** başarısız gör, uygula, `cargo test watch` → geçer. **Step 5:** Commit `dosya izleme`.

### Task 7: Akış ve komutlar (`flow.rs`, `lib.rs`)
**Interfaces — Consumes:** 1–6. **Produces:**
- `enum Adim{Yedek,Paket,Oyun,Uygula}`, `enum Hal{Bekliyor,Suruyor,Tamam,Hata}`, `struct Durum{adim,hal,mesaj:String}` (serde küçük harf)
- `trait World` (oyun süreçleri, dosya kullanımı, yazma, başlatma, saat/bekleme): akış testte sahte dünyayla yürür
- `run(world:&dyn World, emit:&dyn Fn(Durum))->Result<(),FlowError>`
- Komutlar: `oyna`, `orijinale_don`, `ayar_oku`, `ayar_yaz`, `bilgi` (`{surum, sha256_kisa, oyun_bulundu}`), `gunlugu_ac`. Olay adı `durum`.

Zamanlama: oyun için 15 dakika; giriş ekranı için `AstralIsle*.pak` 10 ms'de bir sorgulanır; oyun `Texts.pak` dosyasını o an kullanıyorsa en çok 5 sn beklenir. `users_of` `None` ise oyun açıldıktan 5 sn sonra yazılır. Oyun kapanınca `restore`.

- [ ] **Step 1: Sahte dünyayla başarısız testler:** `sira_dogru`, `yedek_yoksa_oyuna_yazilmaz`, `oyun_aciksa_baslamaz`, `ikinci_oyna_reddedilir` (Review Focus 5), `oyun_15_dakikada_acilmazsa_hata`, `giris_ekranindan_once_kapanirsa_hata`, `kilitli_dosya_adi_mesajda`, `oyun_kapaninca_geri_konur`.
- [ ] **Step 2–4:** başarısız gör, uygula (arka plan iş parçacığı), `cargo test` → hepsi geçer.
- [ ] **Step 5:** Günlük yazımında kullanıcı profil yolunu `%USERPROFILE%` yap; testi `gunlukte_kullanici_adi_yok`.
- [ ] **Step 6:** Commit `akış ve komutlar`.

### Task 8: Arayüz
**Interfaces — Consumes:** Task 7 komutları ve `durum` olayı. **Produces:** `durum.ts`: `indirge(onceki:AdimDurumu[], d:Durum):AdimDurumu[]`.

- [ ] **Step 1: Başarısız Vitest testleri:** `indirge` yalnızca ilgili adımı değiştirir; `suruyor` iken TÜRKÇE OYNA ve Orijinale Dön kapalı; hata mesajı `role="alert"` ile görünür; uyarı onaylanmadan oynanamaz; feragatname tasarımdaki metinle aynı.
- [ ] **Step 2–4:** başarısız gör, bileşenleri yaz, `npm test` → geçer. Klavye odağı görünür, düğmeler etiketli.
- [ ] **Step 5:** Commit `arayüz`.

### Task 9: Amblem, sahne ve hareket
**Files:** `Amblem.tsx`, `Sahne.tsx`, `stil.css`, `ASSETS.md`, uygulama simgesi.

- [ ] **Step 1:** Test: `Sahne` hali `bosta|calisiyor|hata` olarak `data-hal` ile taşır; amblem açılışı yalnızca ilk çizimde oynar.
- [ ] **Step 2:** SVG'leri sıfırdan çiz: kristal çekirdek, pirinç halka, dişliler, üç yıldız bulutu katmanı. Süreler: 2,5 sn, 6 sn, 4 sn. `prefers-reduced-motion` ve gizli pencerede durur.
- [ ] **Step 3:** Uygulamayı çalıştır; boşta, çalışırken ve hata ekran görüntülerini al, kullanıcıya göster.
- [ ] **Step 4:** `ASSETS.md`: her görsel, kaynağı "bu proje için çizildi", yazı tipinin lisansı.
- [ ] **Step 5:** Commit `amblem ve hareket`.

### Task 10: Kurulum paketi ve gerçek deneme
- [ ] **Step 1:** NSIS, `currentUser`. `npm run tauri build` → kurulum exe'si oluşur; içinde `.pak` olmadığını listele.
- [ ] **Step 2:** `README.md`: kurulum, kullanım, geri dönme, risk uyarısı, derleme.
- [ ] **Step 3:** Gerçek `Texts.pak` kopyasıyla paketi üret; çevrilen satır sayısını bildir.
- [ ] **Step 4:** Kullanıcıyla oyun testi: açılır, metin Türkçe, kapanınca dosyanın SHA-256'sı ilk hâliyle aynı. Kullanıcı onayı olmadan oyun klasörüne yazılmaz.
- [ ] **Step 5:** Commit `kurulum ve belge`. Yayınlama yok.
