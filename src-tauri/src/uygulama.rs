//! Tauri komutları ve akışın gerçek dünyası.
use std::fs::{self, OpenOptions};
use std::io::Write;
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::{Arc, Mutex};
use std::time::{Duration, Instant};

use serde::Serialize;
use tauri::{AppHandle, Emitter, Manager, State};
use tauri_plugin_dialog::{DialogExt, MessageDialogButtons};
use tauri_plugin_opener::OpenerExt;

use crate::backup::{sha256_file, Backup, BackupState};
use crate::config::{Config, Launcher};
use crate::flow::{self, gizle, Durum, Mesgul, Sonuc, World};
use crate::{game, guncelle, haber, sources, translate, watch, KORUNAN, TOPLULUK};

const KLASOR: &str = "TR Dil Yamasi Araci";
const GUNCELLEME: &str = "guncelleme";
const OYUN_YOK: &str = "Oyun klasörü bulunamadı. Ayarlar'dan içinde \"data\" klasörü olan oyun klasörünü seç.";

struct Uygulama {
    kok: PathBuf,
    mesgul: AtomicBool,
    /// Oyunun dosyasına dokunan işler sırayla yürür; açılıştaki onarım da bunu bekler.
    sira: Mutex<()>,
}

impl Uygulama {
    fn ayar_yolu(&self) -> PathBuf {
        self.kok.join("ayar.json")
    }
    fn ayar(&self) -> Config {
        Config::load(&self.ayar_yolu())
    }
    fn yedek(&self) -> Backup {
        Backup { dir: self.kok.join("yedek") }
    }
    fn gunluk(&self) -> PathBuf {
        self.kok.join("gunluk.txt")
    }
    fn yaz(&self, mesaj: &str) {
        let profil = std::env::var("USERPROFILE").unwrap_or_default();
        let mesaj = if profil.is_empty() { mesaj.to_owned() } else { gizle(mesaj, &profil) };
        if let Ok(mut f) = OpenOptions::new().create(true).append(true).open(self.gunluk()) {
            let _ = writeln!(f, "{} {mesaj}", chrono::Local::now().format("%Y-%m-%d %H:%M:%S"));
        }
    }
    fn oyun(&self) -> Option<PathBuf> {
        game::find_game(&self.ayar(), &game::installed_locations(), &game::drives())
    }
}

fn metin<E: ToString>(e: E) -> String {
    e.to_string()
}

/// Akışın gerçek oyunla teması
struct Gercek<'a> {
    u: &'a Uygulama,
    ayar: Config,
    metinler: PathBuf,
    adalar: Vec<PathBuf>,
    adres: String,
    basla: Instant,
}

impl<'a> Gercek<'a> {
    fn yeni(u: &'a Uygulama) -> Sonuc<Self> {
        let oyun = u.oyun().ok_or(OYUN_YOK)?;
        let ayar = u.ayar();
        let programlar = game::find_launchers();
        let (_, adres) = programlar
            .iter()
            .find(|(l, _)| Some(*l) == ayar.baslatici)
            .or(programlar.first())
            .ok_or("Astrum Play veya VK Play bulunamadı. Birini kurup oyunu oradan bir kez aç, sonra yeniden dene.")?;
        let metinler = game::texts_pak(&oyun);
        let adalar = fs::read_dir(metinler.parent().unwrap())
            .map_err(metin)?
            .flatten()
            .map(|e| e.path())
            .filter(|p| p.file_name().is_some_and(|n| {
                let n = n.to_string_lossy();
                n.starts_with("AstralIsle") && n.ends_with(".pak")
            }))
            .collect();
        Ok(Gercek { u, ayar, metinler, adalar, adres: adres.clone(), basla: Instant::now() })
    }

    fn oyun_kullaniyor(&self, p: &Path) -> Option<bool> {
        let oyun = watch::game_pids();
        watch::users_of(p).map(|k| k.iter().any(|id| oyun.contains(id)))
    }
}

impl World for Gercek<'_> {
    fn game_running(&self) -> bool {
        !watch::game_pids().is_empty()
    }

    fn backup(&self) -> Sonuc<String> {
        Ok(match self.u.yedek().ensure(&self.metinler).map_err(metin)? {
            BackupState::Created => "Orijinal dosya yedeklendi",
            BackupState::Refreshed => "Oyun güncellenmiş, yedek yenilendi",
            BackupState::Current => "Yedek güncel",
            BackupState::Restored => "Orijinal dosya geri kondu",
        }
        .into())
    }

    fn package(&self) -> Sonuc<(Vec<u8>, String)> {
        let dir = self.u.kok.join("paket");
        let bugun = chrono::Local::now().format("%Y-%m-%d").to_string();
        let s = sources::update(&dir, &sources::Web::default(), &bugun).map_err(metin)?;
        let resmi = self.u.yedek().pak();
        let ozet = |p: &Path| sha256_file(p).map_err(metin);
        let imza = [
            ozet(&resmi)?,
            ozet(&s.english)?,
            ozet(&s.turkish)?,
            translate::fingerprint(TOPLULUK),
            translate::fingerprint(KORUNAN),
            self.ayar.harfleri_koru.to_string(),
            env!("CARGO_PKG_VERSION").into(),
        ]
        .join("\n");
        let (paket, damga) = (dir.join("turkce.pak"), dir.join("turkce.txt"));
        if paket.exists() && fs::read_to_string(&damga).is_ok_and(|d| d == imza) {
            return Ok((fs::read(paket).map_err(metin)?, "Dil paketi hazır".into()));
        }
        let _ = fs::remove_file(&damga);
        let girdi = translate::Inputs {
            official: &resmi,
            english: &s.english,
            turkish: &s.turkish,
            own: TOPLULUK,
            protected: KORUNAN,
            keep_letters: self.ayar.harfleri_koru,
        };
        let r = translate::build(&girdi, &paket).map_err(metin)?;
        // Yanlış ya da boş bir kaynak metinle üretilen paket oyuna konmaz.
        if r.translated * 2 < r.total {
            return Err("Üretilen paketin yarısından azı Türkçe. Kaynak metin tanınmadı, oyuna dokunulmadı.".into());
        }
        fs::write(&damga, imza).map_err(metin)?;
        let yuzde = r.translated * 100 / r.total.max(1);
        Ok((fs::read(paket).map_err(metin)?, format!("Dil paketi hazırlandı, metnin %{yuzde}'i Türkçe")))
    }

    fn launch(&self) -> Sonuc<()> {
        game::launch(&self.adres).map_err(metin)
    }

    fn unchanged(&self) -> Sonuc<()> {
        match self.u.yedek().matches(&self.metinler) {
            true => Ok(()),
            false => Err("Oyun az önce güncellendi, metin dosyasına dokunulmadı. Oyunu kapatıp yeniden Türkçe Oyna'ya bas.".into()),
        }
    }

    fn login_screen(&self) -> Option<bool> {
        if self.adalar.is_empty() {
            return None;
        }
        self.oyun_kullaniyor(&self.metinler)?;
        Some(self.adalar.iter().any(|p| self.oyun_kullaniyor(p) == Some(true)))
    }

    fn texts_in_use(&self) -> bool {
        self.oyun_kullaniyor(&self.metinler) == Some(true)
    }

    fn apply(&self, content: &[u8]) -> Sonuc<()> {
        self.u.yedek().mark_writing().map_err(metin)?;
        watch::overwrite(&self.metinler, content).map_err(|e| format!("Texts.pak değiştirilemedi: {e}"))
    }

    fn restore(&self) -> Sonuc<()> {
        // Oyun açıkken güncellendiyse yeni asıl dosya ezilmez, yedeklenir.
        self.u.yedek().ensure(&self.metinler).map(drop).map_err(metin)
    }

    fn now(&self) -> Duration {
        self.basla.elapsed()
    }

    fn sleep(&self, d: Duration) {
        std::thread::sleep(d)
    }
}

#[derive(Serialize)]
struct Bilgi {
    surum: &'static str,
    sha256_kisa: Option<String>,
    oyun_klasoru: Option<PathBuf>,
    baslaticilar: Vec<Launcher>,
}

const MESGUL: &str = "Bir işlem zaten sürüyor.";

/// Uzun işi arayüzü bekletmeden, aynı anda tek iş olacak biçimde yürütür.
async fn tek_is(u: Arc<Uygulama>, is: impl FnOnce(&Uygulama) -> Sonuc<()> + Send + 'static) -> Sonuc<()> {
    tauri::async_runtime::spawn_blocking(move || {
        let _kilit = Mesgul::al(&u.mesgul).ok_or(MESGUL)?;
        let _sira = u.sira.lock().unwrap_or_else(|z| z.into_inner());
        let r = is(&u);
        if let Err(e) = &r {
            u.yaz(&format!("HATA: {e}"));
        }
        r
    })
    .await
    .map_err(metin)?
}

#[tauri::command]
async fn oyna(app: AppHandle, u: State<'_, Arc<Uygulama>>) -> Sonuc<()> {
    tek_is(u.inner().clone(), move |u| {
        if !u.ayar().uyari_onaylandi {
            return Err("Önce risk uyarısını onayla.".into());
        }
        flow::run(&Gercek::yeni(u)?, &|d: Durum| {
            u.yaz(&format!("{:?} {:?}: {}", d.adim, d.hal, d.mesaj));
            let _ = app.emit("durum", d);
        })?;
        u.yaz("Oyun kapandı, orijinal dosya yerinde");
        Ok(())
    })
    .await
}

#[tauri::command]
async fn orijinale_don(u: State<'_, Arc<Uygulama>>) -> Sonuc<()> {
    tek_is(u.inner().clone(), |u| {
        if !watch::game_pids().is_empty() {
            return Err("Oyun açık. Önce oyunu kapat.".into());
        }
        let pak = game::texts_pak(&u.oyun().ok_or(OYUN_YOK)?);
        u.yedek().ensure(&pak).map_err(metin)?;
        u.yaz("Orijinal dosya yerinde");
        Ok(())
    })
    .await
}

#[tauri::command]
fn ayar_oku(u: State<Arc<Uygulama>>) -> Config {
    u.ayar()
}

#[tauri::command]
fn ayar_yaz(ayar: Config, u: State<Arc<Uygulama>>) -> Sonuc<()> {
    // Taşınmış eski klasör, öteki ayarların kaydını engellemesin.
    if ayar.oyun_klasoru != u.ayar().oyun_klasoru && ayar.oyun_klasoru.as_ref().is_some_and(|p| !game::is_game_dir(p)) {
        return Err(r"Bu klasörde data\Packs\Texts.pak yok. Oyunun ana klasörünü seç.".into());
    }
    ayar.save(&u.ayar_yolu()).map_err(metin)
}

#[tauri::command]
async fn bilgi(u: State<'_, Arc<Uygulama>>) -> Sonuc<Bilgi> {
    let u = u.inner().clone();
    tauri::async_runtime::spawn_blocking(move || Bilgi {
        surum: env!("CARGO_PKG_VERSION"),
        sha256_kisa: sha256_file(&u.kok.join("paket").join("turkce.pak")).ok().map(|s| s[..8].into()),
        oyun_klasoru: u.oyun(),
        baslaticilar: game::find_launchers().into_iter().map(|(l, _)| l).collect(),
    })
    .await
    .map_err(metin)
}

#[tauri::command]
async fn haberler(u: State<'_, Arc<Uygulama>>) -> Sonuc<Vec<haber::Haber>> {
    let u = u.inner().clone();
    tauri::async_runtime::spawn_blocking(move || {
        haber::getir(&sources::Web::default(), &u.kok.join("haberler.json")).map_err(|e| {
            u.yaz(&format!("Haberler alınamadı: {e}"));
            e.to_string()
        })
    })
    .await
    .map_err(metin)?
}

/// Kurulu olandan yeni bir sürüm varsa numarası
#[tauri::command]
async fn guncelleme_bak(app: AppHandle, u: State<'_, Arc<Uygulama>>) -> Sonuc<Option<String>> {
    let (u, kurulu) = (u.inner().clone(), app.package_info().version.to_string());
    tauri::async_runtime::spawn_blocking(move || {
        guncelle::bak(&sources::Web::default(), &kurulu).map(|y| y.map(|y| y.surum)).map_err(|e| {
            u.yaz(&format!("Yeni sürüme bakılamadı: {e}"));
            e.to_string()
        })
    })
    .await
    .map_err(metin)?
}

/// Yeni sürümü indirir, doğrular ve kurar. Kurulum bitince araç yeniden açılır.
#[tauri::command]
async fn guncelle_kur(app: AppHandle, u: State<'_, Arc<Uygulama>>) -> Sonuc<()> {
    let kurulu = app.package_info().version.to_string();
    tek_is(u.inner().clone(), move |u| {
        let web = sources::Web::default();
        let Some(yeni) = guncelle::bak(&web, &kurulu).map_err(metin)? else { return Ok(()) };
        let dosya = guncelle::indir(&web, &yeni, &u.kok.join(GUNCELLEME)).map_err(metin)?;
        // /P: yalnız ilerleme penceresi, /R: bitince aracı aç, /UPDATE: üzerine kur
        std::process::Command::new(dosya).args(["/P", "/R", "/UPDATE"]).spawn().map_err(metin)?;
        u.yaz(&format!("Araç {} sürümüne güncelleniyor", yeni.surum));
        app.exit(0);
        Ok(())
    })
    .await
}

#[tauri::command]
fn haber_ac(adres: String, app: AppHandle) -> Sonuc<()> {
    if !haber::adres_gecerli(&adres) {
        return Err("Bu adres açılamaz.".into());
    }
    app.opener().open_url(adres, None::<&str>).map_err(metin)
}

#[tauri::command]
fn gunlugu_ac(app: AppHandle, u: State<Arc<Uygulama>>) -> Sonuc<()> {
    u.yaz("Günlük açıldı");
    app.opener().open_path(u.gunluk().to_string_lossy(), None::<&str>).map_err(metin)
}

/// Önceki kullanımda araç kapandıysa oyunda kalan yamalı dosyayı geri alır.
fn acilista_onar(u: &Uygulama) {
    let _sira = u.sira.lock().unwrap_or_else(|z| z.into_inner());
    if !u.yedek().pak().exists() || !watch::game_pids().is_empty() {
        return;
    }
    let Some(oyun) = u.oyun() else { return };
    match u.yedek().ensure(&game::texts_pak(&oyun)) {
        Ok(BackupState::Restored) => u.yaz("Açılışta orijinal dosya geri kondu"),
        Ok(_) => {}
        Err(e) => u.yaz(&format!("Açılışta onarılamadı: {e}")),
    }
}

fn kapatma_sorusu(pencere: &tauri::Window) {
    let p = pencere.clone();
    pencere
        .dialog()
        .message("Bir işlem sürüyor. Şimdi kapatırsan oyundaki orijinal dosya, bu aracı bir sonraki açışında geri konur. Yine de kapatılsın mı?")
        .title("TR Dil Yaması Aracı")
        .buttons(MessageDialogButtons::OkCancelCustom("Kapat".into(), "Açık kalsın".into()))
        .parent(pencere)
        .show(move |kapat| {
            if kapat {
                let _ = p.destroy();
            }
        });
}

pub fn run() {
    tauri::Builder::default()
        .plugin(tauri_plugin_single_instance::init(|app, _, _| {
            if let Some(p) = app.get_webview_window("main") {
                let _ = p.unminimize();
                let _ = p.set_focus();
            }
        }))
        .plugin(tauri_plugin_opener::init())
        .plugin(tauri_plugin_dialog::init())
        .setup(|app| {
            let kok = app.path().local_data_dir()?.join(KLASOR);
            fs::create_dir_all(&kok)?;
            let u = Arc::new(Uygulama { kok, mesgul: AtomicBool::new(false), sira: Mutex::new(()) });
            app.manage(u.clone());
            std::thread::spawn(move || {
                let _ = fs::remove_dir_all(u.kok.join(GUNCELLEME));
                acilista_onar(&u)
            });
            Ok(())
        })
        .on_window_event(|pencere, olay| {
            if let tauri::WindowEvent::CloseRequested { api, .. } = olay {
                if pencere.state::<Arc<Uygulama>>().mesgul.load(Ordering::Acquire) {
                    api.prevent_close();
                    kapatma_sorusu(pencere);
                }
            }
        })
        .invoke_handler(tauri::generate_handler![oyna, orijinale_don, ayar_oku, ayar_yaz, bilgi, haberler, haber_ac, guncelleme_bak, guncelle_kur, gunlugu_ac])
        .run(tauri::generate_context!())
        .expect("uygulama başlatılamadı");
}
