//! Dosyayı hangi süreçlerin açtığını Windows'a sorar. Oyunun sürecine dokunmaz.
use std::fs::OpenOptions;
use std::io::{self, Write};
use std::os::windows::{fs::OpenOptionsExt, io::AsRawHandle};
use std::path::Path;

use windows_sys::Wdk::Storage::FileSystem::NtQueryInformationFile;
use windows_sys::Win32::Foundation::{CloseHandle, INVALID_HANDLE_VALUE};
use windows_sys::Win32::Storage::FileSystem::{FILE_READ_ATTRIBUTES, FILE_SHARE_DELETE, FILE_SHARE_READ, FILE_SHARE_WRITE};
use windows_sys::Win32::System::Diagnostics::ToolHelp::{
    CreateToolhelp32Snapshot, Process32FirstW, Process32NextW, PROCESSENTRY32W, TH32CS_SNAPPROCESS,
};
use windows_sys::Win32::System::IO::IO_STATUS_BLOCK;

const GAME_EXE: &str = "AOgame.exe";
/// FileProcessIdsUsingFileInformation
const PROCESS_IDS_USING_FILE: i32 = 47;

pub fn game_pids() -> Vec<u32> {
    let mut out = Vec::new();
    // SAFETY: yapı sıfırlanıp boyutu yazılır; tutamak her yolda kapatılır.
    unsafe {
        let snapshot = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
        if snapshot == INVALID_HANDLE_VALUE {
            return out;
        }
        let mut e: PROCESSENTRY32W = std::mem::zeroed();
        e.dwSize = size_of::<PROCESSENTRY32W>() as u32;
        let mut more = Process32FirstW(snapshot, &mut e) != 0;
        while more {
            let len = e.szExeFile.iter().position(|c| *c == 0).unwrap_or(e.szExeFile.len());
            if String::from_utf16_lossy(&e.szExeFile[..len]).eq_ignore_ascii_case(GAME_EXE) {
                out.push(e.th32ProcessID);
            }
            more = Process32NextW(snapshot, &mut e) != 0;
        }
        CloseHandle(snapshot);
    }
    out
}

/// None: sorgu bu bilgisayarda çalışmıyor ya da dosya açılamadı.
pub fn users_of(p: &Path) -> Option<Vec<u32>> {
    let file = OpenOptions::new()
        .access_mode(FILE_READ_ATTRIBUTES)
        .share_mode(FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE)
        .open(p)
        .ok()?;
    // Düzen: sayı (u32, 8 bayta tamamlanır), ardından işaretçi boyunda süreç kimlikleri
    let mut data = [0usize; 1024];
    // SAFETY: tampon ve boyutu uyuşur, tutamak çağrı boyunca açıktır.
    let status = unsafe {
        let mut io: IO_STATUS_BLOCK = std::mem::zeroed();
        NtQueryInformationFile(
            file.as_raw_handle() as _,
            &mut io,
            data.as_mut_ptr().cast(),
            size_of_val(&data) as u32,
            PROCESS_IDS_USING_FILE,
        )
    };
    let count = (data[0] & 0xFFFF_FFFF).min(data.len() - 1);
    (status == 0).then(|| data[1..=count].iter().map(|id| *id as u32).collect())
}

pub fn overwrite(p: &Path, content: &[u8]) -> io::Result<()> {
    let mut file = OpenOptions::new().write(true).share_mode(FILE_SHARE_READ | FILE_SHARE_WRITE).open(p)?;
    file.set_len(0)?;
    file.write_all(content)?;
    file.sync_all()
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::fs::{self, File};

    #[test]
    fn dosyayi_acan_surec_gorunur() {
        let d = tempfile::tempdir().unwrap();
        let p = d.path().join("Аллоды.pak");
        fs::write(&p, b"abc").unwrap();
        let ben = std::process::id();
        let f = File::open(&p).unwrap();
        assert!(users_of(&p).unwrap().contains(&ben));
        drop(f);
        assert!(!users_of(&p).unwrap().contains(&ben));
        assert_eq!(users_of(&d.path().join("yok")), None);
    }

    #[test]
    fn okunan_dosya_degistirilir_ve_artik_kalmaz() {
        let d = tempfile::tempdir().unwrap();
        let p = d.path().join("a.pak");
        fs::write(&p, b"uzun icerik").unwrap();
        let _f = File::open(&p).unwrap();
        overwrite(&p, b"kisa").unwrap();
        assert_eq!(fs::read(&p).unwrap(), b"kisa");
        assert!(overwrite(&d.path().join("yok"), b"x").is_err());
        assert!(!d.path().join("yok").exists());
    }
}
