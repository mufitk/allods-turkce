//! Resmî Türkçe ve İngilizce metni indirir. İnen dosya doğrulanmadan eldekinin yerini almaz.
use std::fs::{self, File};
use std::io::{self, Read};
use std::path::{Path, PathBuf};
use std::time::Duration;

use regex::Regex;
use serde::{Deserialize, Serialize};

use crate::backup::sha256_file;
use crate::pak::{read_lines, EN, TR};

pub const ENGLISH_INFO: &str = "https://raw.githubusercontent.com/HerasX/Allods-English/main/version.json";
pub const ENGLISH_PREFIX: &str = "https://github.com/HerasX/Allods-English/";
pub const TURKISH_LIST: &str = "https://static.gc.my.games/torrents/patches/allodstr0.xml";
const MAX_FILE: u64 = 300 << 20;

#[derive(Debug, Clone, thiserror::Error)]
pub enum SourceError {
    #[error("bağlantı kurulamadı: {0}")]
    Network(String),
    #[error("inen dosya geçersiz: {0}")]
    Invalid(String),
    #[error("{0} indirilemedi ve elde kopyası yok. İnternet bağlantını denetleyip yeniden dene.")]
    NoCopy(&'static str),
}

pub trait Fetch {
    fn text(&self, url: &str) -> Result<String, SourceError>;
    fn file(&self, url: &str, to: &Path) -> Result<(), SourceError>;
}

/// Gerçek ağ
pub struct Web(ureq::Agent);

impl Default for Web {
    fn default() -> Self {
        Self::new(Duration::from_secs(20))
    }
}

impl Web {
    /// `stall`: sunucu bu süre boyunca hiç veri göndermezse vazgeçilir.
    fn new(stall: Duration) -> Self {
        let config = ureq::Agent::config_builder()
            .timeout_connect(Some(Duration::from_secs(10)))
            .timeout_recv_response(Some(stall))
            .timeout_per_read(Some(stall))
            .timeout_global(Some(Duration::from_secs(900)))
            .build();
        Web(config.into())
    }
}

fn network(e: impl ToString) -> SourceError {
    SourceError::Network(e.to_string())
}

impl Fetch for Web {
    fn text(&self, url: &str) -> Result<String, SourceError> {
        self.0.get(url).call().map_err(network)?.body_mut().read_to_string().map_err(network)
    }

    fn file(&self, url: &str, to: &Path) -> Result<(), SourceError> {
        let body = self.0.get(url).call().map_err(network)?.into_body();
        let mut file = File::create(to).map_err(network)?;
        io::copy(&mut body.into_reader().take(MAX_FILE), &mut file).map_err(network)?;
        Ok(())
    }
}

#[derive(Debug)]
pub struct Sources {
    pub turkish: PathBuf,
    pub english: PathBuf,
}

#[derive(Default, Serialize, Deserialize)]
#[serde(default)]
struct Stamp {
    ingilizce_sha: String,
    turkce_surum: u32,
    turkce_gun: String,
}

#[derive(Deserialize)]
struct EnglishInfo {
    pak_url: String,
    pak_sha256: String,
}

fn invalid(e: impl ToString) -> SourceError {
    SourceError::Invalid(e.to_string())
}

/// Geçici dosyaya indirir; `check` geçerse hedefin yerine koyar.
fn download(f: &dyn Fetch, url: &str, to: &Path, check: impl Fn(&Path) -> Result<(), SourceError>) -> Result<(), SourceError> {
    let temp = to.with_extension("indirilen");
    let result = f.file(url, &temp).and_then(|_| check(&temp)).and_then(|_| fs::rename(&temp, to).map_err(invalid));
    let _ = fs::remove_file(&temp);
    result
}

fn update_english(f: &dyn Fetch, to: &Path, stamp: &mut Stamp) -> Result<(), SourceError> {
    let info: EnglishInfo = serde_json::from_str(&f.text(ENGLISH_INFO)?).map_err(invalid)?;
    let sha = info.pak_sha256.to_lowercase();
    if to.exists() && stamp.ingilizce_sha == sha {
        return Ok(());
    }
    if !info.pak_url.starts_with(ENGLISH_PREFIX) {
        return Err(invalid("beklenmeyen adres"));
    }
    download(f, &info.pak_url, to, |p| match sha256_file(p).map_err(invalid)? == sha {
        true => Ok(()),
        false => Err(invalid("SHA-256 tutmuyor")),
    })?;
    stamp.ingilizce_sha = sha;
    Ok(())
}

fn update_turkish(f: &dyn Fetch, to: &Path, stamp: &mut Stamp, today: &str) -> Result<(), SourceError> {
    if to.exists() && stamp.turkce_gun == today {
        return Ok(());
    }
    let list = f.text(TURKISH_LIST)?;
    let re = Regex::new(r"allodstrdistrib([0-9]+)\.torrent").unwrap();
    let mut versions: Vec<u32> = re.captures_iter(&list).filter_map(|c| c[1].parse().ok()).collect();
    versions.sort_unstable_by(|a, b| b.cmp(a));
    versions.dedup();
    let mut last = invalid("sürüm listesi boş");
    for v in versions {
        if to.exists() && v == stamp.turkce_surum {
            stamp.turkce_gun = today.into();
            return Ok(());
        }
        for server in ["master", "source"] {
            // Bu sunucu https desteklemez: dosya yalnızca metin tablosu olarak okunur.
            let url = format!("http://{server}.pkg.gc.my.games/packages/allodstrdistrib{v}/data/Packs/Texts.pak");
            let check = |p: &Path| read_lines(p, TR).and(read_lines(p, EN)).map(|_| ()).map_err(invalid);
            match download(f, &url, to, check) {
                Ok(()) => {
                    stamp.turkce_surum = v;
                    stamp.turkce_gun = today.into();
                    return Ok(());
                }
                Err(e) => last = e,
            }
        }
    }
    Err(last)
}

/// `today`: YYYY-AA-GG. Türkçe metin günde en çok bir kez denetlenir.
pub fn update(dir: &Path, f: &dyn Fetch, today: &str) -> Result<Sources, SourceError> {
    fs::create_dir_all(dir).map_err(invalid)?;
    let stamp_path = dir.join("kaynak.json");
    let mut stamp: Stamp = fs::read(&stamp_path).ok().and_then(|b| serde_json::from_slice(&b).ok()).unwrap_or_default();
    let s = Sources { turkish: dir.join("turkce_kaynak.pak"), english: dir.join("ingilizce_kaynak.pak") };
    let english = update_english(f, &s.english, &mut stamp);
    let turkish = update_turkish(f, &s.turkish, &mut stamp, today);
    let _ = fs::write(&stamp_path, serde_json::to_vec(&stamp).unwrap());
    if english.is_err() && !s.english.exists() {
        return Err(SourceError::NoCopy("İngilizce metin"));
    }
    if turkish.is_err() && !s.turkish.exists() {
        return Err(SourceError::NoCopy("Resmî Türkçe metin"));
    }
    Ok(s)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::backup::sha256_file;
    use crate::pak::{test_yardim::paket, EN, RU, TR};
    use std::cell::RefCell;
    use std::collections::HashMap;
    use std::fs;

    #[derive(Default)]
    struct Sahte {
        yanit: HashMap<String, Vec<u8>>,
        istek: RefCell<Vec<String>>,
    }
    impl Fetch for Sahte {
        fn text(&self, url: &str) -> Result<String, SourceError> {
            self.istek.borrow_mut().push(url.into());
            self.yanit.get(url).map(|b| String::from_utf8(b.clone()).unwrap()).ok_or(SourceError::Network(url.into()))
        }
        fn file(&self, url: &str, to: &Path) -> Result<(), SourceError> {
            self.istek.borrow_mut().push(url.into());
            let b = self.yanit.get(url).ok_or(SourceError::Network(url.into()))?;
            fs::write(to, b).unwrap();
            Ok(())
        }
    }

    const PAK_URL: &str = "https://github.com/HerasX/Allods-English/releases/download/v1/a.pak";
    fn tr_url(sunucu: &str, n: u32) -> String {
        format!("http://{sunucu}.pkg.gc.my.games/packages/allodstrdistrib{n}/data/Packs/Texts.pak")
    }

    struct Ortam { d: tempfile::TempDir, en: Vec<u8>, tr: Vec<u8>, sha: String }
    fn ortam() -> Ortam {
        let d = tempfile::tempdir().unwrap();
        let k = tempfile::tempdir().unwrap();
        let (a, b) = (k.path().join("a"), k.path().join("b"));
        paket(&a, &[(EN, &["Yes"]), (RU, &["Да"])]);
        paket(&b, &[(EN, &["Yes"]), (TR, &["Evet"])]);
        Ortam { d, en: fs::read(&a).unwrap(), tr: fs::read(&b).unwrap(), sha: sha256_file(&a).unwrap() }
    }
    fn bilgi(url: &str, sha: &str) -> Vec<u8> {
        format!(r#"{{"version":"1","pak_url":"{url}","pak_sha256":"{sha}"}}"#).into_bytes()
    }
    fn tam(o: &Ortam) -> Sahte {
        Sahte { yanit: HashMap::from([
            (ENGLISH_INFO.into(), bilgi(PAK_URL, &o.sha.to_uppercase())),
            (PAK_URL.into(), o.en.clone()),
            (TURKISH_LIST.into(), b"<a>allodstrdistrib9.torrent allodstrdistrib12.torrent</a>".to_vec()),
            (tr_url("master", 12), o.tr.clone()),
        ]), ..Default::default() }
    }
    fn dosya_sayisi(o: &Ortam) -> usize {
        fs::read_dir(o.d.path()).unwrap().filter(|e| e.as_ref().unwrap().file_name().to_string_lossy().contains("indirilen")).count()
    }

    #[test]
    fn iki_kaynak_iner_ve_ayni_gun_yeniden_inmez() {
        let o = ortam();
        let f = tam(&o);
        let s = update(o.d.path(), &f, "2026-12-24").unwrap();
        assert_eq!(fs::read(&s.english).unwrap(), o.en);
        assert_eq!(fs::read(&s.turkish).unwrap(), o.tr);
        f.istek.borrow_mut().clear();
        update(o.d.path(), &f, "2026-12-24").unwrap();
        assert_eq!(*f.istek.borrow(), [ENGLISH_INFO]);
        f.istek.borrow_mut().clear();
        update(o.d.path(), &f, "2026-12-25").unwrap();
        assert_eq!(*f.istek.borrow(), [ENGLISH_INFO, TURKISH_LIST]);
    }

    #[test]
    fn gecersiz_inen_dosya_eldekini_bozmaz() {
        let o = ortam();
        update(o.d.path(), &tam(&o), "1").unwrap();
        let mut f = tam(&o);
        f.yanit.insert(ENGLISH_INFO.into(), bilgi(PAK_URL, &"0".repeat(64)));
        f.yanit.insert(TURKISH_LIST.into(), b"allodstrdistrib13.torrent".to_vec());
        for s in ["master", "source"] {
            f.yanit.insert(tr_url(s, 13), b"<html>404</html>".to_vec());
        }
        let s = update(o.d.path(), &f, "2").unwrap();
        assert_eq!(fs::read(&s.english).unwrap(), o.en);
        assert_eq!(fs::read(&s.turkish).unwrap(), o.tr);
        assert_eq!(dosya_sayisi(&o), 0);
    }

    #[test]
    fn yabanci_adres_istenmez() {
        let o = ortam();
        let mut f = tam(&o);
        f.yanit.insert(ENGLISH_INFO.into(), bilgi("https://kotu.example/a.pak", &o.sha));
        assert!(matches!(update(o.d.path(), &f, "1"), Err(SourceError::NoCopy(_))));
        assert!(!f.istek.borrow().iter().any(|u| u.contains("kotu")));
    }

    #[test]
    fn internet_yoksa_eldeki_kullanilir() {
        let o = ortam();
        assert!(matches!(update(o.d.path(), &Sahte::default(), "1"), Err(SourceError::NoCopy(_))));
        update(o.d.path(), &tam(&o), "1").unwrap();
        assert!(update(o.d.path(), &Sahte::default(), "2").is_ok());
    }

    #[test]
    fn sunucu_ve_surum_sirayla_denenir() {
        let o = ortam();
        let mut f = tam(&o);
        f.yanit.remove(&tr_url("master", 12));
        f.yanit.insert(tr_url("source", 9), o.tr.clone());
        update(o.d.path(), &f, "1").unwrap();
        let i: Vec<_> = f.istek.borrow().iter().filter(|u| u.contains("/packages/")).cloned().collect();
        assert_eq!(i, [tr_url("master", 12), tr_url("source", 12), tr_url("master", 9), tr_url("source", 9)]);
    }

    #[test]
    fn susan_sunucu_beklenmez() {
        use std::io::{Read, Write};
        for baslik in [&b""[..], b"HTTP/1.1 200 OK\r\nContent-Length: 100\r\n\r\nyarim"] {
            let dinle = std::net::TcpListener::bind("127.0.0.1:0").unwrap();
            let url = format!("http://{}/a", dinle.local_addr().unwrap());
            std::thread::spawn(move || {
                let (mut s, _) = dinle.accept().unwrap();
                let _ = s.read(&mut [0; 1024]);
                let _ = s.write_all(baslik);
                std::thread::sleep(Duration::from_secs(4));
            });
            let basla = std::time::Instant::now();
            let d = tempfile::tempdir().unwrap();
            assert!(Web::new(Duration::from_millis(300)).file(&url, &d.path().join("a")).is_err());
            assert!(basla.elapsed() < Duration::from_secs(2), "{:?}", basla.elapsed());
        }
    }
}
