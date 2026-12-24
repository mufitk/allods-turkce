//! Oyunun asıl metin dosyasını yedekler ve geri koyar.
use std::fs::{self, File};
use std::io;
use std::path::{Path, PathBuf};

use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};

use crate::pak::{is_official, read_lines, EN, RU};

pub struct Backup {
    pub dir: PathBuf,
}

#[derive(Debug, PartialEq)]
pub enum BackupState {
    Created,
    Refreshed,
    Current,
    Restored,
}

#[derive(Debug, thiserror::Error)]
pub enum BackupError {
    #[error("{file} başka bir program tarafından kullanılıyor. O programı kapatıp yeniden dene.")]
    Locked { file: String },
    #[error("Oyundaki metin dosyası başka bir yamayla değiştirilmiş ve uygun yedek yok. VK Play / Astrum Play'de oyunun dosyalarını denetlet, sonra yeniden dene.")]
    NoCleanCopy,
    #[error("Dosya işlemi başarısız: {0}")]
    Io(#[from] io::Error),
}

#[derive(Serialize, Deserialize)]
struct Info {
    sha256: String,
    boyut: u64,
}

pub fn sha256_file(p: &Path) -> io::Result<String> {
    let mut hash = Sha256::new();
    let mut file = File::open(p)?;
    let mut buf = vec![0; 1 << 16];
    loop {
        match io::Read::read(&mut file, &mut buf)? {
            0 => return Ok(hash.finalize().iter().map(|b| format!("{b:02x}")).collect()),
            n => hash.update(&buf[..n]),
        }
    }
}

/// Paylaşım (32), kilit (33) ve açık dosyanın yerine koyamama (5) hataları
fn on_file(p: &Path) -> impl Fn(io::Error) -> BackupError + '_ {
    move |e| match e.raw_os_error() {
        Some(5 | 32 | 33) => BackupError::Locked { file: p.file_name().unwrap_or_default().to_string_lossy().into() },
        _ => BackupError::Io(e),
    }
}

/// Aynı klasörde geçici dosyaya kopyalar, özetini denetler, sonra hedefin yerine koyar.
fn replace(from: &Path, to: &Path, sha: &str) -> Result<(), BackupError> {
    let temp = to.with_extension("trdy-gecici");
    let result = fs::copy(from, &temp)
        .and_then(|_| match sha256_file(&temp)? == sha {
            true => fs::rename(&temp, to),
            false => Err(io::Error::other("kopyanın özeti tutmuyor")),
        })
        .map_err(on_file(to));
    if result.is_err() {
        let _ = fs::remove_file(&temp);
    }
    result
}

impl Backup {
    pub fn pak(&self) -> PathBuf {
        self.dir.join("Texts.pak")
    }

    fn info(&self) -> Option<Info> {
        serde_json::from_slice(&fs::read(self.dir.join("yedek.json")).ok()?).ok()
    }

    /// Doğrulanmış yedeğin özeti
    fn verified(&self) -> Option<String> {
        let info = self.info()?;
        (sha256_file(&self.pak()).ok()? == info.sha256).then_some(info.sha256)
    }

    pub fn verify(&self) -> bool {
        self.verified().is_some()
    }

    /// Oyundaki dosyanın asıl olmasını ve sağlam yedeğinin bulunmasını sağlar.
    pub fn ensure(&self, game: &Path) -> Result<BackupState, BackupError> {
        let state = self.settle(game)?;
        let _ = fs::remove_file(self.mark());
        Ok(state)
    }

    fn settle(&self, game: &Path) -> Result<BackupState, BackupError> {
        File::open(game).map_err(on_file(game))?;
        let backup = self.verified();
        if is_official(game) {
            let sha = sha256_file(game).map_err(on_file(game))?;
            if backup.as_ref() == Some(&sha) {
                return Ok(BackupState::Current);
            }
            let first = !self.pak().exists();
            fs::create_dir_all(&self.dir)?;
            replace(game, &self.pak(), &sha)?;
            let info = Info { sha256: sha, boyut: fs::metadata(self.pak())?.len() };
            fs::write(self.dir.join("yedek.json"), serde_json::to_vec(&info).unwrap())?;
            return Ok(if first { BackupState::Created } else { BackupState::Refreshed });
        }
        if !backup.is_some_and(|sha| self.half_written(game, &sha) || self.same_version(game)) {
            return Err(BackupError::NoCleanCopy);
        }
        self.restore(game)?;
        Ok(BackupState::Restored)
    }

    /// Oyundaki dosya, doğrulanmış yedeğin aynısı mı?
    pub fn matches(&self, game: &Path) -> bool {
        self.verified().is_some_and(|sha| sha256_file(game).is_ok_and(|g| g == sha))
    }

    /// Oyunun dosyasına yazmadan hemen önce çağrılır; yarıda kalan yazma buradan anlaşılır.
    pub fn mark_writing(&self) -> Result<(), BackupError> {
        let info = self.info().ok_or(BackupError::NoCleanCopy)?;
        let mut file = File::create(self.mark())?;
        io::Write::write_all(&mut file, info.sha256.as_bytes())?;
        Ok(file.sync_all()?)
    }

    fn mark(&self) -> PathBuf {
        self.dir.join("yaziliyor.txt")
    }

    /// Yazmamız yarıda kalmış: işaret yedeği gösteriyor ve oyundaki dosya hiç okunamıyor.
    fn half_written(&self, game: &Path, backup: &str) -> bool {
        fs::read_to_string(self.mark()).is_ok_and(|m| m == backup) && read_lines(game, RU).is_err()
    }

    /// Yamalı pakette oyunun Rusçası İngilizce girdisinde durur; yedeğinkiyle aynı olmalı.
    fn same_version(&self, patched: &Path) -> bool {
        match (read_lines(patched, EN), read_lines(&self.pak(), RU)) {
            (Ok(a), Ok(b)) => a == b,
            _ => false,
        }
    }

    pub fn restore(&self, game: &Path) -> Result<(), BackupError> {
        let sha = self.verified().ok_or(BackupError::NoCleanCopy)?;
        if sha256_file(game).map_err(on_file(game))? == sha {
            return Ok(());
        }
        replace(&self.pak(), game, &sha)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::pak::{test_yardim::paket, EN, RU};
    use std::fs;
    use std::os::windows::fs::OpenOptionsExt;

    struct Ortam {
        _d: tempfile::TempDir,
        oyun: PathBuf,
        yedek: Backup,
    }

    fn ortam() -> Ortam {
        let d = tempfile::tempdir().unwrap();
        let oyun = d.path().join("Аллоды Онлайн").join("Texts.pak");
        fs::create_dir_all(oyun.parent().unwrap()).unwrap();
        Ortam { oyun, yedek: Backup { dir: d.path().join("yedek") }, _d: d }
    }
    const V1: &[&str] = &["Привет", "мир"];
    const V2: &[&str] = &["Привет", "мир", "новое"];
    fn resmi(p: &Path, ru: &[&str]) { paket(p, &[(EN, &["Hi"]), (RU, ru)]); }
    /// Yamalı pakette Rusça tablo İngilizce girdisindedir.
    fn yamali(p: &Path, ru: &[&str]) { paket(p, &[(EN, ru), (RU, &["Merhaba", "dünya"])]); }

    #[test]
    fn ilk_yedek_ve_tekrari() {
        let o = ortam();
        assert!(!o.yedek.verify());
        resmi(&o.oyun, V1);
        assert_eq!(o.yedek.ensure(&o.oyun).unwrap(), BackupState::Created);
        assert!(o.yedek.verify());
        assert_eq!(fs::read(o.yedek.pak()).unwrap(), fs::read(&o.oyun).unwrap());
        assert_eq!(o.yedek.ensure(&o.oyun).unwrap(), BackupState::Current);
    }

    #[test]
    fn yarim_kalan_yama_geri_alinir() {
        let o = ortam();
        resmi(&o.oyun, V1);
        o.yedek.ensure(&o.oyun).unwrap();
        yamali(&o.oyun, V1);
        assert_eq!(o.yedek.ensure(&o.oyun).unwrap(), BackupState::Restored);
        assert_eq!(fs::read(o.yedek.pak()).unwrap(), fs::read(&o.oyun).unwrap());
        assert_eq!(fs::read_dir(o.oyun.parent().unwrap()).unwrap().count(), 1, "geçici dosya kaldı");
    }

    #[test]
    fn oyun_guncellenince_yedek_yenilenir() {
        let o = ortam();
        resmi(&o.oyun, V1);
        o.yedek.ensure(&o.oyun).unwrap();
        resmi(&o.oyun, V2);
        let yeni = fs::read(&o.oyun).unwrap();
        assert_eq!(o.yedek.ensure(&o.oyun).unwrap(), BackupState::Refreshed);
        assert_eq!(fs::read(&o.oyun).unwrap(), yeni);
        assert_eq!(fs::read(o.yedek.pak()).unwrap(), yeni);
    }

    #[test]
    fn eski_surumun_yedegi_yeni_oyuna_konmaz() {
        let o = ortam();
        resmi(&o.oyun, V1);
        o.yedek.ensure(&o.oyun).unwrap();
        yamali(&o.oyun, V2);
        let once = fs::read(&o.oyun).unwrap();
        assert!(matches!(o.yedek.ensure(&o.oyun), Err(BackupError::NoCleanCopy)));
        assert_eq!(fs::read(&o.oyun).unwrap(), once);
    }

    #[test]
    fn bozuk_yedek_kullanilmaz() {
        let o = ortam();
        resmi(&o.oyun, V1);
        o.yedek.ensure(&o.oyun).unwrap();
        fs::write(o.yedek.pak(), b"bozuk").unwrap();
        yamali(&o.oyun, V1);
        let once = fs::read(&o.oyun).unwrap();
        assert!(!o.yedek.verify());
        assert!(matches!(o.yedek.ensure(&o.oyun), Err(BackupError::NoCleanCopy)));
        assert!(o.yedek.restore(&o.oyun).is_err());
        assert_eq!(fs::read(&o.oyun).unwrap(), once);
    }

    #[test]
    fn kilitli_dosya_adiyla_bildirilir() {
        let o = ortam();
        resmi(&o.oyun, V1);
        o.yedek.ensure(&o.oyun).unwrap();
        let _k = fs::OpenOptions::new().read(true).share_mode(0).open(&o.oyun).unwrap();
        assert!(matches!(o.yedek.ensure(&o.oyun), Err(BackupError::Locked { file }) if file == "Texts.pak"));
        assert!(matches!(o.yedek.restore(&o.oyun), Err(BackupError::Locked { file }) if file == "Texts.pak"));
    }

    #[test]
    fn yarida_kalan_yazma_onarilir() {
        let o = ortam();
        resmi(&o.oyun, V1);
        o.yedek.ensure(&o.oyun).unwrap();
        let asil = fs::read(&o.oyun).unwrap();
        o.yedek.mark_writing().unwrap();
        fs::write(&o.oyun, &asil[..asil.len() / 2]).unwrap();
        assert_eq!(o.yedek.ensure(&o.oyun).unwrap(), BackupState::Restored);
        assert_eq!(fs::read(&o.oyun).unwrap(), asil);
        // Onarım bitince işaret kalkar: sonraki bozulma bizim işimiz değildir.
        fs::write(&o.oyun, b"").unwrap();
        assert!(matches!(o.yedek.ensure(&o.oyun), Err(BackupError::NoCleanCopy)));
    }

    #[test]
    fn isaret_varken_baska_surumun_dosyasi_ezilmez() {
        let o = ortam();
        resmi(&o.oyun, V1);
        o.yedek.ensure(&o.oyun).unwrap();
        o.yedek.mark_writing().unwrap();
        yamali(&o.oyun, V2);
        let once = fs::read(&o.oyun).unwrap();
        assert!(matches!(o.yedek.ensure(&o.oyun), Err(BackupError::NoCleanCopy)));
        assert_eq!(fs::read(&o.oyun).unwrap(), once);
    }

    #[test]
    fn guncellenen_dosya_yedekle_ayni_sayilmaz() {
        let o = ortam();
        resmi(&o.oyun, V1);
        assert!(!o.yedek.matches(&o.oyun));
        o.yedek.ensure(&o.oyun).unwrap();
        assert!(o.yedek.matches(&o.oyun));
        resmi(&o.oyun, V2);
        assert!(!o.yedek.matches(&o.oyun));
    }
}
