//! "TÜRKÇE OYNA" akışı: yedek, paket, oyunu açma, metni değiştirme, geri koyma.
use std::sync::atomic::{AtomicBool, Ordering};
use std::time::Duration;

use serde::Serialize;

#[derive(Debug, Clone, Copy, PartialEq, Serialize)]
#[serde(rename_all = "lowercase")]
pub enum Adim {
    Yedek,
    Paket,
    Oyun,
    Uygula,
}

#[derive(Debug, Clone, Copy, PartialEq, Serialize)]
#[serde(rename_all = "lowercase")]
pub enum Hal {
    Suruyor,
    Tamam,
    Hata,
}

#[derive(Debug, Clone, PartialEq, Serialize)]
pub struct Durum {
    pub adim: Adim,
    pub hal: Hal,
    pub mesaj: String,
}

pub type Sonuc<T> = Result<T, String>;

/// Akışın dış dünyayla bütün teması
pub trait World {
    fn game_running(&self) -> bool;
    fn backup(&self) -> Sonuc<String>;
    fn package(&self) -> Sonuc<(Vec<u8>, String)>;
    fn launch(&self) -> Sonuc<()>;
    /// Oyundaki dosya hâlâ yedeklenen dosya mı? Başlatıcı bu arada oyunu güncellemiş olabilir.
    fn unchanged(&self) -> Sonuc<()>;
    /// Oyun giriş ekranını yükledi mi? None: bu bilgisayarda sorulamıyor.
    fn login_screen(&self) -> Option<bool>;
    fn texts_in_use(&self) -> bool;
    fn apply(&self, content: &[u8]) -> Sonuc<()>;
    fn restore(&self) -> Sonuc<()>;
    fn now(&self) -> Duration;
    fn sleep(&self, d: Duration);
}

const START_LIMIT: Duration = Duration::from_secs(15 * 60);
const LOGIN_LIMIT: Duration = Duration::from_secs(10 * 60);
const BUSY_LIMIT: Duration = Duration::from_secs(5);
const NO_QUERY_WAIT: Duration = Duration::from_secs(5);
const RESTORE_LIMIT: Duration = Duration::from_secs(30);

pub fn run(w: &dyn World, emit: &dyn Fn(Durum)) -> Sonuc<()> {
    let say = |adim, hal, mesaj: &str| emit(Durum { adim, hal, mesaj: mesaj.into() });
    // Adımı yürütür; hatayı o adımın üstünde bildirir.
    let step = |adim, start: &str, work: &dyn Fn() -> Sonuc<String>| {
        say(adim, Hal::Suruyor, start);
        match work() {
            Ok(m) => {
                say(adim, Hal::Tamam, &m);
                Ok(())
            }
            Err(e) => {
                say(adim, Hal::Hata, &e);
                Err(e)
            }
        }
    };

    step(Adim::Yedek, "Orijinal dosya denetleniyor", &|| match w.game_running() {
        true => Err("Oyun zaten açık. Oyunu kapatıp yeniden dene.".into()),
        false => w.backup(),
    })?;

    let content = std::cell::RefCell::new(Vec::new());
    step(Adim::Paket, "Dil paketi hazırlanıyor", &|| {
        let (c, message) = w.package()?;
        content.replace(c);
        Ok(message)
    })?;

    step(Adim::Oyun, "Oyun bekleniyor", &|| {
        w.launch()?;
        let end = w.now() + START_LIMIT;
        while !w.game_running() {
            if w.now() >= end {
                return Err("Oyun 15 dakikada açılmadı. Açan programı denetleyip yeniden dene.".into());
            }
            w.sleep(Duration::from_millis(100));
        }
        Ok("Oyun açıldı".into())
    })?;

    // Yazma başladıysa hata olsa da oyun kapanınca asıl dosya geri konur.
    let written = std::cell::Cell::new(false);
    let applied = step(Adim::Uygula, "Giriş ekranı bekleniyor", &|| {
        w.unchanged()?;
        wait_login(w)?;
        // Oyun dosyayı okurken değiştirmek oyunu dondurabilir.
        let end = w.now() + BUSY_LIMIT;
        while w.texts_in_use() {
            if w.now() >= end {
                return Err("Oyun metin dosyasını kullanıyor, Türkçe uygulanamadı. Oyunu kapatıp yeniden dene.".into());
            }
            w.sleep(Duration::from_millis(20));
        }
        written.set(true);
        w.apply(&content.borrow())?;
        Ok("Türkçe uygulandı. İyi oyunlar!".into())
    });
    if !written.get() {
        return applied;
    }

    while w.game_running() {
        w.sleep(Duration::from_secs(1));
    }
    // Oyun kapanırken dosya kısa süre kilitli kalabilir.
    let end = w.now() + RESTORE_LIMIT;
    loop {
        match w.restore() {
            Ok(()) => return applied,
            Err(e) if w.now() >= end => {
                say(Adim::Yedek, Hal::Hata, &e);
                return Err(e);
            }
            Err(_) => w.sleep(Duration::from_millis(500)),
        }
    }
}

fn wait_login(w: &dyn World) -> Sonuc<()> {
    if w.login_screen().is_none() {
        w.sleep(NO_QUERY_WAIT);
    }
    let end = w.now() + LOGIN_LIMIT;
    loop {
        if !w.game_running() {
            return Err("Oyun giriş ekranına gelmeden kapandı. Yeniden dene.".into());
        }
        if w.login_screen() != Some(false) {
            return Ok(());
        }
        if w.now() >= end {
            return Err("Giriş ekranı 10 dakikada algılanmadı, oyuna dokunulmadı. Ayarlar'daki oyun klasörünü ve oyunu açan programı denetle.".into());
        }
        w.sleep(Duration::from_millis(10));
    }
}

/// Aynı anda tek iş: tutamak düşünce kilit açılır.
pub struct Mesgul<'a>(&'a AtomicBool);

impl<'a> Mesgul<'a> {
    pub fn al(b: &'a AtomicBool) -> Option<Self> {
        (!b.swap(true, Ordering::Acquire)).then(|| Mesgul(b))
    }
}

impl Drop for Mesgul<'_> {
    fn drop(&mut self) {
        self.0.store(false, Ordering::Release)
    }
}

/// Günlükte kullanıcı adı görünmesin.
pub fn gizle(mesaj: &str, profil: &str) -> String {
    let kalip = regex::escape(profil).replace(r"\\", r"[\\/]");
    regex::Regex::new(&format!("(?i){kalip}")).unwrap().replace_all(mesaj, "%USERPROFILE%").into_owned()
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::cell::{Cell, RefCell};

    /// Saniyelerle yazılmış senaryo
    struct Sahte {
        saat: Cell<Duration>,
        acilis: Cell<Option<u64>>,
        kapanis: u64,
        giris: Option<u64>,
        sorgu: bool,
        metin_bos: u64,
        yedek: Sonuc<String>,
        geri_kilit: Cell<u32>,
        guncellendi: bool,
        yazma_hatasi: bool,
        olay: RefCell<Vec<&'static str>>,
    }
    fn sahte() -> Sahte {
        Sahte {
            saat: Cell::default(), acilis: Cell::new(Some(20)), kapanis: 500, giris: Some(40), sorgu: true, metin_bos: 0,
            yedek: Ok("yedek".into()), geri_kilit: Cell::new(0), guncellendi: false, yazma_hatasi: false, olay: RefCell::default(),
        }
    }
    impl Sahte {
        fn sn(&self) -> u64 { self.saat.get().as_secs() }
        fn yaz(&self, s: &'static str) { self.olay.borrow_mut().push(s) }
        fn calis(&self) -> (Sonuc<()>, Vec<Durum>) {
            let d = RefCell::new(vec![]);
            let r = run(self, &|x| d.borrow_mut().push(x));
            (r, d.into_inner())
        }
    }
    impl World for Sahte {
        fn game_running(&self) -> bool { self.acilis.get().is_some_and(|a| a <= self.sn() && self.sn() < self.kapanis) }
        fn backup(&self) -> Sonuc<String> { self.yaz("yedek"); self.yedek.clone() }
        fn package(&self) -> Sonuc<(Vec<u8>, String)> { self.yaz("paket"); Ok((vec![1], "p".into())) }
        fn launch(&self) -> Sonuc<()> { self.yaz("ac"); Ok(()) }
        fn unchanged(&self) -> Sonuc<()> { if self.guncellendi { Err("güncellendi".into()) } else { Ok(()) } }
        fn login_screen(&self) -> Option<bool> { self.sorgu.then(|| self.giris.is_some_and(|g| self.sn() >= g)) }
        fn texts_in_use(&self) -> bool { self.sn() < self.metin_bos }
        fn apply(&self, c: &[u8]) -> Sonuc<()> { assert_eq!(c, [1]); self.yaz("uygula"); if self.yazma_hatasi { Err("disk dolu".into()) } else { Ok(()) } }
        fn restore(&self) -> Sonuc<()> {
            if self.geri_kilit.get() > 0 { self.geri_kilit.set(self.geri_kilit.get() - 1); return Err("Texts.pak kilitli".into()); }
            assert!(!self.game_running()); self.yaz("geri"); Ok(())
        }
        fn now(&self) -> Duration { self.saat.get() }
        fn sleep(&self, d: Duration) { assert!(!d.is_zero()); self.saat.set(self.saat.get() + d) }
    }

    #[test]
    fn sira_dogru_ve_kapaninca_geri_konur() {
        let w = sahte();
        w.geri_kilit.set(3);
        let (r, d) = w.calis();
        assert_eq!(r, Ok(()));
        assert_eq!(*w.olay.borrow(), ["yedek", "paket", "ac", "uygula", "geri"]);
        let biten: Vec<_> = d.iter().filter(|x| x.hal == Hal::Tamam).map(|x| x.adim).collect();
        assert_eq!(biten, [Adim::Yedek, Adim::Paket, Adim::Oyun, Adim::Uygula]);
    }

    #[test]
    fn yedek_yoksa_oyuna_dokunulmaz() {
        let w = Sahte { yedek: Err("Texts.pak kullanılıyor".into()), ..sahte() };
        let (r, d) = w.calis();
        assert_eq!(r, Err("Texts.pak kullanılıyor".into()));
        assert_eq!(*w.olay.borrow(), ["yedek"]);
        let son = d.last().unwrap();
        assert_eq!((son.adim, son.hal, son.mesaj.as_str()), (Adim::Yedek, Hal::Hata, "Texts.pak kullanılıyor"));
    }

    #[test]
    fn oyun_aciksa_baslamaz() {
        let w = Sahte { acilis: Cell::new(Some(0)), ..sahte() };
        assert!(w.calis().0.is_err());
        assert!(w.olay.borrow().is_empty());
    }

    #[test]
    fn oyun_15_dakikada_acilmazsa_hata() {
        let w = Sahte { acilis: Cell::new(None), ..sahte() };
        let (r, d) = w.calis();
        assert!(r.is_err());
        assert_eq!(d.last().unwrap().adim, Adim::Oyun);
        assert!((900..=901).contains(&w.sn()));
        assert!(!w.olay.borrow().contains(&"uygula"));
    }

    #[test]
    fn giris_ekranindan_once_kapanirsa_uygulanmaz() {
        let w = Sahte { giris: None, kapanis: 60, ..sahte() };
        let (r, d) = w.calis();
        assert!(r.is_err());
        assert_eq!(d.last().unwrap().adim, Adim::Uygula);
        assert!(!w.olay.borrow().contains(&"uygula"));
    }

    #[test]
    fn oyun_metni_okurken_beklenir_ama_5_saniyeden_cok_degil() {
        let w = Sahte { metin_bos: 43, ..sahte() };
        assert_eq!(w.calis().0, Ok(()));
        let w = Sahte { metin_bos: 400, ..sahte() };
        assert!(w.calis().0.is_err());
        assert!(!w.olay.borrow().contains(&"uygula"));
    }

    #[test]
    fn sorgu_calismazsa_5_saniye_sonra_uygulanir() {
        let w = Sahte { sorgu: false, ..sahte() };
        assert_eq!(w.calis().0, Ok(()));
        assert!(w.olay.borrow().contains(&"uygula"));
    }

    #[test]
    fn ikinci_is_reddedilir() {
        let b = AtomicBool::new(false);
        let ilk = Mesgul::al(&b);
        assert!(ilk.is_some());
        assert!(Mesgul::al(&b).is_none());
        drop(ilk);
        assert!(Mesgul::al(&b).is_some());
    }

    #[test]
    fn gunlukte_kullanici_adi_yok() {
        let m = gizle(r"C:\Users\Örnek\a ve c:/users/örnek/b", r"C:\Users\Örnek");
        assert_eq!(m, r"%USERPROFILE%\a ve %USERPROFILE%/b");
    }

    #[test]
    fn acilirken_guncellenen_oyuna_dokunulmaz() {
        let w = Sahte { guncellendi: true, ..sahte() };
        let (r, d) = w.calis();
        assert_eq!(r, Err("güncellendi".into()));
        assert_eq!(d.last().unwrap().adim, Adim::Uygula);
        assert_eq!(*w.olay.borrow(), ["yedek", "paket", "ac"]);
    }

    #[test]
    fn yazma_yarida_kalirsa_oyun_kapaninca_geri_konur() {
        let w = Sahte { yazma_hatasi: true, ..sahte() };
        assert_eq!(w.calis().0, Err("disk dolu".into()));
        assert_eq!(*w.olay.borrow(), ["yedek", "paket", "ac", "uygula", "geri"]);
        assert!(w.sn() >= 500);
    }

    #[test]
    fn giris_ekrani_sonsuza_dek_beklenmez() {
        let w = Sahte { giris: None, kapanis: 50_000, ..sahte() };
        let hata = w.calis().0.unwrap_err();
        assert!(hata.contains("oyun klasörünü"), "{hata}");
        assert!((620..=621).contains(&w.sn()), "{}", w.sn());
        assert!(!w.olay.borrow().contains(&"uygula"));
    }
}
