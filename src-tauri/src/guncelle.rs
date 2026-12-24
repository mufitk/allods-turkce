//! Aracın kendi yeni sürümü: GitHub sürüm sayfasından öğrenilir, özeti doğrulanmadan çalıştırılmaz.
use std::fs;
use std::path::{Path, PathBuf};

use crate::backup::sha256_file;
use crate::sources::{Fetch, SourceError};

pub const SON_SURUM: &str = "https://api.github.com/repos/mufitk/allods-turkce/releases/latest";
const ETIKET: &str = "tr-dil-yamasi-v";

#[derive(Debug, Clone, PartialEq)]
pub struct Yeni {
    pub surum: String,
    pub adres: String,
    pub ozet: String,
}

fn sayilar(s: &str) -> Option<[u32; 3]> {
    let v: Vec<u32> = s.split('.').map(|p| p.parse().ok()).collect::<Option<_>>()?;
    v.try_into().ok()
}

/// Sürüm sayfasının yanıtından, kurulu olandan yeniyse kurulacak dosya
fn sec(yanit: &str, kurulu: &str) -> Result<Option<Yeni>, SourceError> {
    let gecersiz = || SourceError::Invalid("sürüm bilgisi".into());
    let j: serde_json::Value = serde_json::from_str(yanit).map_err(|_| gecersiz())?;
    let surum = j["tag_name"].as_str().and_then(|t| t.strip_prefix(ETIKET)).ok_or_else(gecersiz)?;
    if sayilar(surum).ok_or_else(gecersiz)? <= sayilar(kurulu).ok_or_else(gecersiz)? {
        return Ok(None);
    }
    let ad = format!("TR-Dil-Yamasi-Araci_{surum}_x64-setup.exe");
    let adres = format!("https://github.com/mufitk/allods-turkce/releases/download/{ETIKET}{surum}/{ad}");
    let dosya = j["assets"].as_array().and_then(|v| v.iter().find(|a| a["name"] == ad.as_str())).ok_or_else(gecersiz)?;
    let ozet = dosya["digest"].as_str().and_then(|d| d.strip_prefix("sha256:")).filter(|d| d.len() == 64).ok_or_else(gecersiz)?;
    Ok(Some(Yeni { surum: surum.into(), adres, ozet: ozet.to_lowercase() }))
}

pub fn bak(web: &impl Fetch, kurulu: &str) -> Result<Option<Yeni>, SourceError> {
    sec(&web.text(SON_SURUM)?, kurulu)
}

/// Kurulum dosyasını indirir; özeti tutmazsa siler.
pub fn indir(web: &impl Fetch, y: &Yeni, klasor: &Path) -> Result<PathBuf, SourceError> {
    let yerel = |e: std::io::Error| SourceError::Invalid(e.to_string());
    fs::create_dir_all(klasor).map_err(yerel)?;
    let dosya = klasor.join("kurulum.exe");
    let r = web.file(&y.adres, &dosya).and_then(|_| match sha256_file(&dosya) {
        Ok(o) if o.eq_ignore_ascii_case(&y.ozet) => Ok(()),
        _ => Err(SourceError::Invalid("kurulum dosyası doğrulanamadı".into())),
    });
    if let Err(e) = r {
        let _ = fs::remove_file(&dosya);
        return Err(e);
    }
    Ok(dosya)
}

#[cfg(test)]
mod tests {
    use super::*;

    const ABC: &str = "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad";
    fn yanit(surum: &str, ozet: &str) -> String {
        format!(r#"{{"tag_name":"tr-dil-yamasi-v{surum}","assets":[{{"name":"TR-Dil-Yamasi-Kur.bat"}},{{"name":"TR-Dil-Yamasi-Araci_{surum}_x64-setup.exe","digest":"{ozet}","browser_download_url":"https://kotu.site/a.exe"}}]}}"#)
    }
    struct Sahte(&'static [u8]);
    impl Fetch for Sahte {
        fn text(&self, _: &str) -> Result<String, SourceError> { unreachable!() }
        fn file(&self, _: &str, to: &Path) -> Result<(), SourceError> {
            fs::write(to, self.0).unwrap();
            Ok(())
        }
    }

    #[test]
    fn yalniz_daha_yeni_surum_onerilir() {
        let o = format!("sha256:{ABC}");
        let y = sec(&yanit("0.10.0", &o), "0.9.9").unwrap().unwrap();
        assert_eq!((y.surum.as_str(), y.ozet.as_str()), ("0.10.0", ABC));
        // adres yanıttan alınmaz, her zaman projenin kendi sürüm sayfasıdır
        assert_eq!(y.adres, "https://github.com/mufitk/allods-turkce/releases/download/tr-dil-yamasi-v0.10.0/TR-Dil-Yamasi-Araci_0.10.0_x64-setup.exe");
        assert_eq!(sec(&yanit("0.3.1", &o), "0.3.1").unwrap(), None);
        assert_eq!(sec(&yanit("0.3.1", &o), "0.4.0").unwrap(), None);
    }

    #[test]
    fn ozeti_ya_da_etiketi_bozuk_surum_onerilmez() {
        assert!(sec(&yanit("0.4.0", ""), "0.3.1").is_err());
        assert!(sec(&yanit("0.4.0/../x", &format!("sha256:{ABC}")), "0.3.1").is_err());
        assert!(sec(r#"{"message":"API rate limit exceeded"}"#, "0.3.1").is_err());
    }

    #[test]
    fn ozeti_tutmayan_dosya_silinir() {
        let d = tempfile::tempdir().unwrap();
        let y = Yeni { surum: "1.0.0".into(), adres: String::new(), ozet: ABC.into() };
        assert!(indir(&Sahte(b"baska"), &y, d.path()).is_err());
        assert!(!d.path().join("kurulum.exe").exists());
        assert_eq!(fs::read(indir(&Sahte(b"abc"), &y, d.path()).unwrap()).unwrap(), b"abc");
    }
}
