//! Oyun klasörünü ve onu açan programı bulur.
use std::path::{Path, PathBuf};

use windows_sys::Win32::UI::{Shell::ShellExecuteW, WindowsAndMessaging::SW_SHOWNORMAL};
use winreg::{enums::*, RegKey, HKEY};

use crate::config::{Config, Launcher};

pub const GAME_NAME: &str = "Аллоды Онлайн";
const SCHEMES: [&str; 3] = ["mailrugames", "vkplay", "astrumplay"];
const PARENTS: [&str; 7] = ["VK Play", "VKPlay", "Astrum Play", "AstrumPlay", "Games/VK Play", "Games/Astrum Play", "Games"];

#[derive(Debug, thiserror::Error)]
pub enum GameError {
    #[error("Bu adres açılamaz: {0}")]
    Scheme(String),
    #[error("Oyunu açan program başlatılamadı (kod {0}).")]
    Launch(isize),
}

pub fn texts_pak(game: &Path) -> PathBuf {
    game.join("data").join("Packs").join("Texts.pak")
}

pub fn is_game_dir(p: &Path) -> bool {
    texts_pak(p).is_file()
}

pub fn find_game(c: &Config, installed: &[PathBuf], drives: &[PathBuf]) -> Option<PathBuf> {
    let on_drives = drives.iter().flat_map(|d| PARENTS.iter().map(move |p| d.join(p).join(GAME_NAME)));
    c.oyun_klasoru.iter().cloned().chain(installed.iter().cloned()).chain(on_drives).find(|p| is_game_dir(p))
}

/// Windows'un kurulu programlar listesindeki oyun klasörleri
pub fn installed_locations() -> Vec<PathBuf> {
    const KEYS: [(HKEY, &str); 3] = [
        (HKEY_CURRENT_USER, r"SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall"),
        (HKEY_LOCAL_MACHINE, r"SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall"),
        (HKEY_LOCAL_MACHINE, r"SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall"),
    ];
    let mut out = Vec::new();
    for (root, path) in KEYS {
        let Ok(list) = RegKey::predef(root).open_subkey(path) else { continue };
        for key in list.enum_keys().flatten().filter_map(|k| list.open_subkey(k).ok()) {
            if key.get_value::<String, _>("DisplayName").is_ok_and(|n| n == GAME_NAME) {
                out.extend(key.get_value::<String, _>("InstallLocation").ok().map(PathBuf::from));
            }
        }
    }
    out
}

pub fn drives() -> Vec<PathBuf> {
    ('C'..='Z').map(|c| PathBuf::from(format!("{c}:\\"))).filter(|p| p.exists()).collect()
}

/// Adres türünü açan komuttan program ve oyun adresi
pub fn parse_command(scheme: &str, command: &str) -> Option<(Launcher, String)> {
    let command = command.trim();
    let exe = match command.strip_prefix('"') {
        Some(rest) => rest.split('"').next()?,
        None => &command[..command.to_ascii_lowercase().find(".exe")? + 4],
    };
    let exe = Path::new(exe);
    if !exe.is_file() {
        return None;
    }
    // Eski mailrugames adresi iki programdan birine ait olabilir; başka program (ör. site açan cmd.exe) sayılmaz.
    let ad = exe.file_name()?.to_string_lossy().to_lowercase();
    let who = if ad.starts_with("astrum") {
        Launcher::Astrum
    } else if ad.starts_with("gamecenter") || ad.starts_with("vkplay") {
        Launcher::Vk
    } else {
        return None;
    };
    Some((who, format!("{scheme}://play/0.359")))
}

pub fn find_launchers() -> Vec<(Launcher, String)> {
    let mut out: Vec<(Launcher, String)> = Vec::new();
    for scheme in SCHEMES {
        let command = RegKey::predef(HKEY_CLASSES_ROOT)
            .open_subkey(format!(r"{scheme}\shell\open\command"))
            .and_then(|k| k.get_value::<String, _>(""));
        if let Some((who, uri)) = command.ok().and_then(|c| parse_command(scheme, &c)) {
            out.retain(|(w, _)| *w != who); // yeni adres eskisinin yerine geçer
            out.push((who, uri));
        }
    }
    out
}

pub fn launch(uri: &str) -> Result<(), GameError> {
    if !SCHEMES.iter().any(|s| uri.strip_prefix(s).is_some_and(|r| r.starts_with("://play/"))) {
        return Err(GameError::Scheme(uri.into()));
    }
    let wide = |s: &str| s.encode_utf16().chain([0]).collect::<Vec<u16>>();
    let (verb, uri) = (wide("open"), wide(uri));
    // SAFETY: metinler sıfırla biter ve çağrı boyunca yaşar.
    let code = unsafe {
        ShellExecuteW(std::ptr::null_mut(), verb.as_ptr(), uri.as_ptr(), std::ptr::null(), std::ptr::null(), SW_SHOWNORMAL)
    } as isize;
    if code > 32 { Ok(()) } else { Err(GameError::Launch(code)) }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn oyun_kur(p: &Path) {
        std::fs::create_dir_all(p.join("data/Packs")).unwrap();
        std::fs::write(p.join("data/Packs/Texts.pak"), b"x").unwrap();
    }

    #[test]
    fn kiril_ve_bosluklu_yol_diskte_bulunur() {
        let d = tempfile::tempdir().unwrap();
        let oyun = d.path().join("VK Play").join("Аллоды Онлайн");
        oyun_kur(&oyun);
        assert_eq!(find_game(&Config::default(), &[], &[d.path().into()]), Some(oyun));
        assert_eq!(find_game(&Config::default(), &[], &[]), None);
    }

    #[test]
    fn once_ayar_sonra_kayit_defteri_sonra_disk() {
        let d = tempfile::tempdir().unwrap();
        let (a, b, c) = (d.path().join("a"), d.path().join("b"), d.path().join("Games").join("Аллоды Онлайн"));
        for p in [&a, &b, &c] { oyun_kur(p); }
        let mut ayar = Config { oyun_klasoru: Some(a.clone()), ..Default::default() };
        let bul = |k: &Config| find_game(k, &[d.path().join("yok"), b.clone()], &[d.path().into()]);
        assert_eq!(bul(&ayar), Some(a));
        ayar.oyun_klasoru = Some(d.path().join("silinmis"));
        assert_eq!(bul(&ayar), Some(b.clone()));
        assert_eq!(find_game(&ayar, &[], &[d.path().into()]), Some(c));
    }

    #[test]
    fn komuttan_program_anlasilir() {
        let d = tempfile::tempdir().unwrap();
        let (a, v) = (d.path().join("AstrumPlay.exe"), d.path().join("GameCenter.exe"));
        std::fs::write(&a, b"").unwrap();
        std::fs::write(&v, b"").unwrap();
        let k = |p: &Path| format!("\"{}\" \"%1\"", p.display());
        assert_eq!(parse_command("mailrugames", &k(&a)), Some((Launcher::Astrum, "mailrugames://play/0.359".into())));
        assert_eq!(parse_command("vkplay", &k(&v)), Some((Launcher::Vk, "vkplay://play/0.359".into())));
        assert_eq!(parse_command("vkplay", &k(&d.path().join("yok.exe"))), None);
    }

    /// VK Play kaldırılınca adresi, site açan bir cmd.exe komutuna bağlı kalabiliyor.
    #[test]
    fn site_acan_kalinti_program_sayilmaz() {
        let d = tempfile::tempdir().unwrap();
        let cmd = d.path().join("cmd.exe");
        std::fs::write(&cmd, b"").unwrap();
        let kalinti = r#"/c start "" "https://vkplay.ru/about/?gccommand=%1""#;
        assert_eq!(parse_command("vkplay", &format!("{} {kalinti}", cmd.display())), None);
        assert_eq!(parse_command("vkplay", &format!("cmd.exe {kalinti}")), None);
    }

    #[test]
    fn baska_adres_acilmaz() {
        for u in ["https://example.com", "file:///c:/x.exe", "vkplay:/x", "calc.exe"] {
            assert!(matches!(launch(u), Err(GameError::Scheme(_))), "{u}");
        }
    }
}
