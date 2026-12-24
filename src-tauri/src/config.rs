//! Kullanıcı ayarları (`ayar.json`).
use std::io;
use std::path::{Path, PathBuf};

use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum Launcher {
    Astrum,
    Vk,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(default)]
pub struct Config {
    pub oyun_klasoru: Option<PathBuf>,
    pub baslatici: Option<Launcher>,
    pub harfleri_koru: bool,
    pub uyari_onaylandi: bool,
    /// Hareketli arka plan
    pub hareket: bool,
}

impl Default for Config {
    fn default() -> Self {
        Config { oyun_klasoru: None, baslatici: None, harfleri_koru: false, uyari_onaylandi: false, hareket: true }
    }
}

impl Config {
    pub fn load(p: &Path) -> Self {
        std::fs::read(p).ok().and_then(|b| serde_json::from_slice(&b).ok()).unwrap_or_default()
    }

    pub fn save(&self, p: &Path) -> io::Result<()> {
        if let Some(d) = p.parent() {
            std::fs::create_dir_all(d)?;
        }
        std::fs::write(p, serde_json::to_vec_pretty(self)?)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn yazilan_okunur() {
        let d = tempfile::tempdir().unwrap();
        let p = d.path().join("alt/ayar.json");
        let c = Config { oyun_klasoru: Some("C:/Аллоды".into()), baslatici: Some(Launcher::Vk), harfleri_koru: true, uyari_onaylandi: true, hareket: false };
        c.save(&p).unwrap();
        assert_eq!(Config::load(&p), c);
    }

    #[test]
    fn eski_ayar_dosyasinda_hareket_acik_sayilir() {
        let d = tempfile::tempdir().unwrap();
        let p = d.path().join("ayar.json");
        std::fs::write(&p, r#"{"uyari_onaylandi":true}"#).unwrap();
        assert_eq!(Config::load(&p), Config { uyari_onaylandi: true, ..Config::default() });
        assert!(Config::load(&p).hareket);
    }

    #[test]
    fn bozuk_ayar_varsayilan_olur() {
        let d = tempfile::tempdir().unwrap();
        let p = d.path().join("ayar.json");
        assert_eq!(Config::load(&p), Config::default());
        std::fs::write(&p, "{bozuk").unwrap();
        assert_eq!(Config::load(&p), Config::default());
    }
}
