//! Oyunun metin paketi: zip içinde zlib ile sıkıştırılmış UTF-16 metin tabloları.
use std::collections::HashMap;
use std::fs::File;
use std::io::{BufReader, BufWriter, Read, Write};
use std::path::Path;
use std::sync::OnceLock;

use flate2::{read::ZlibDecoder, write::ZlibEncoder, Compression};
use regex::Regex;
use zip::{result::ZipError, write::SimpleFileOptions, CompressionMethod, ZipArchive, ZipWriter};

pub const EN: &str = "Bin/pack.eng_eu.loc";
pub const RU: &str = "Bin/pack.rus.loc";
pub const TR: &str = "Bin/pack.tr.loc";

#[derive(Debug, thiserror::Error)]
pub enum PakError {
    #[error("metin tablosu bozuk: {0}")]
    Corrupt(&'static str),
    #[error("pakette {0} yok")]
    Missing(String),
    #[error("paket açılamadı: {0}")]
    Zip(#[from] zip::result::ZipError),
    #[error("dosya okunamadı ya da yazılamadı: {0}")]
    Io(#[from] std::io::Error),
}

#[derive(Debug, Clone)]
pub struct Table {
    pub signature: [u8; 8],
    pub version: [u8; 4],
    pub prefix: [u8; 16],
    pub lines: Vec<String>,
}

pub type Entries = Vec<(String, Vec<u8>)>;

/// Bir metnin alandaki yerleri 8 bayta tamamlanır.
const ALIGN: usize = 8;

fn number(raw: &[u8], at: usize) -> Result<usize, PakError> {
    let end = at.checked_add(8).ok_or(PakError::Corrupt("konum taşıyor"))?;
    let b = raw.get(at..end).ok_or(PakError::Corrupt("dosya kısa"))?;
    let n = u64::from_le_bytes(b.try_into().unwrap());
    usize::try_from(n).map_err(|_| PakError::Corrupt("sayı çok büyük"))
}

fn fixed<const N: usize>(raw: &[u8], at: usize) -> Result<[u8; N], PakError> {
    raw.get(at..at + N)
        .map(|b| b.try_into().unwrap())
        .ok_or(PakError::Corrupt("dosya kısa"))
}

impl Table {
    /// Düzen: imza(8), satır×2, [uzunluk, konum]…, sürüm(4), alan boyutu, alan. Sayılar 8 bayt.
    pub fn parse(raw: &[u8]) -> Result<Self, PakError> {
        const INDEX: usize = 16;
        let signature = fixed(raw, 0)?;
        let count = number(raw, 8)? / 2;
        let index_len = count
            .checked_mul(16)
            .filter(|n| *n <= raw.len())
            .ok_or(PakError::Corrupt("satır sayısı dosyaya sığmıyor"))?;
        let end = INDEX + index_len;
        let version = fixed(raw, end)?;
        let size = number(raw, end + 4)?;
        let start = end + 12;
        let area = start
            .checked_add(size)
            .and_then(|e| raw.get(start..e))
            .ok_or(PakError::Corrupt("metin alanı eksik"))?;
        let prefix = fixed(area, 0)?;
        let mut lines = Vec::with_capacity(count);
        for i in 0..count {
            let len = number(raw, INDEX + i * 16)?;
            if len == 0 {
                lines.push(String::new());
                continue;
            }
            let at = number(raw, INDEX + i * 16 + 8)?;
            let bytes = len
                .checked_mul(2)
                .and_then(|n| at.checked_add(n))
                .and_then(|e| area.get(at..e))
                .ok_or(PakError::Corrupt("satır alanın dışında"))?;
            let units: Vec<u16> = bytes.chunks_exact(2).map(|b| u16::from_le_bytes([b[0], b[1]])).collect();
            lines.push(String::from_utf16_lossy(&units));
        }
        Ok(Table { signature, version, prefix, lines })
    }

    /// Bu tablonun başlığıyla verilen satırları yazar.
    pub fn to_bytes(&self, lines: &[String]) -> Vec<u8> {
        let mut area = self.prefix.to_vec();
        let mut places: HashMap<&str, usize> = HashMap::from([("", 0)]);
        let mut index = Vec::with_capacity(lines.len() * 16);
        for line in lines {
            let at = *places.entry(line).or_insert_with(|| {
                let at = area.len();
                area.extend(line.encode_utf16().chain([0]).flat_map(u16::to_le_bytes));
                area.resize(area.len().next_multiple_of(ALIGN), 0);
                at
            });
            index.extend((line.encode_utf16().count() as u64).to_le_bytes());
            index.extend((at as u64).to_le_bytes());
        }
        let mut out = Vec::with_capacity(28 + index.len() + area.len());
        out.extend(self.signature);
        out.extend((lines.len() as u64 * 2).to_le_bytes());
        out.extend(index);
        out.extend(self.version);
        out.extend((area.len() as u64).to_le_bytes());
        out.extend(area);
        out
    }
}

pub fn compress(raw: &[u8]) -> Vec<u8> {
    let mut e = ZlibEncoder::new(Vec::new(), Compression::default());
    e.write_all(raw).and_then(|_| e.finish()).expect("belleğe yazma başarısız olmaz")
}

/// Zlib ile sıkıştırılmamış veri olduğu gibi döner.
pub fn decompress(data: &[u8]) -> Result<Vec<u8>, PakError> {
    if data.first() != Some(&0x78) {
        return Ok(data.to_vec());
    }
    let mut out = Vec::new();
    ZlibDecoder::new(data).read_to_end(&mut out)?;
    Ok(out)
}

pub fn read_entries(pak: &Path) -> Result<Entries, PakError> {
    let mut zip = ZipArchive::new(BufReader::new(File::open(pak)?))?;
    (0..zip.len())
        .map(|i| {
            let mut entry = zip.by_index(i)?;
            let mut data = Vec::new();
            entry.read_to_end(&mut data)?;
            Ok((entry.name()?.into_owned(), data))
        })
        .collect()
}

pub fn read_lines(pak: &Path, entry: &str) -> Result<Vec<String>, PakError> {
    let mut zip = ZipArchive::new(BufReader::new(File::open(pak)?))?;
    let mut data = Vec::new();
    match zip.by_name(entry) {
        Ok(mut e) => e.read_to_end(&mut data)?,
        Err(ZipError::FileNotFound) => return Err(PakError::Missing(entry.to_owned())),
        Err(e) => return Err(e.into()),
    };
    Ok(Table::parse(&decompress(&data)?)?.lines)
}

/// Oyun, girdilerin zip içinde sıkıştırılmadan durmasını bekler.
pub fn write_stored(pak: &Path, entries: &[(String, Vec<u8>)]) -> Result<(), PakError> {
    let mut zip = ZipWriter::new(BufWriter::new(File::create(pak)?));
    let options = SimpleFileOptions::default().compression_method(CompressionMethod::Stored);
    for (name, data) in entries {
        if name.ends_with('/') {
            zip.add_directory(name.as_str(), options)?;
        } else {
            zip.start_file(name.as_str(), options)?;
            zip.write_all(data)?;
        }
    }
    zip.finish()?.flush()?;
    Ok(())
}

/// Resmî pakette Rusça bölüm gerçekten Kiril harflidir; yamalı pakette orada başka dil durur.
pub fn is_official(pak: &Path) -> bool {
    let Ok(lines) = read_lines(pak, RU) else { return false };
    let (mut total, mut cyrillic) = (0, 0);
    for line in lines.iter().filter(|l| has_words(l)).take(5000) {
        total += 1;
        cyrillic += line.contains(|c| ('\u{0400}'..='\u{04FF}').contains(&c)) as usize;
    }
    total > 0 && cyrillic * 2 > total
}

pub(crate) fn tag_re() -> &'static Regex {
    static RE: OnceLock<Regex> = OnceLock::new();
    RE.get_or_init(|| Regex::new("<[^>]*>").unwrap())
}

/// Etiketler dışında harf var mı?
pub fn has_words(s: &str) -> bool {
    tag_re().replace_all(s, "").contains(char::is_alphabetic)
}

#[cfg(test)]
pub mod test_yardim {
    use super::*;

    pub fn metinler(s: &[&str]) -> Vec<String> {
        s.iter().map(|x| x.to_string()).collect()
    }

    pub fn tablo() -> Table {
        Table { signature: *b"IMZA0001", version: [1, 2, 3, 4], prefix: [7; 16], lines: vec![] }
    }

    /// Her girdisi (ad, satırlar) olan yapay bir paket yazar.
    pub fn paket(yol: &Path, girdiler: &[(&str, &[&str])]) {
        let e: Entries = girdiler
            .iter()
            .map(|(ad, s)| (ad.to_string(), compress(&tablo().to_bytes(&metinler(s)))))
            .collect();
        write_stored(yol, &e).unwrap();
    }
}

#[cfg(test)]
mod tests {
    use super::{test_yardim::*, *};

    #[test]
    fn tablo_gidis_donus() {
        let s = metinler(&["", "Merhaba", "ğüşİ", "Merhaba", "a\r\nb"]);
        let t = Table::parse(&tablo().to_bytes(&s)).unwrap();
        assert_eq!(t.lines, s);
        assert_eq!((t.signature, t.version, t.prefix), (*b"IMZA0001", [1, 2, 3, 4], [7; 16]));
    }

    #[test]
    fn ayni_metin_bir_kez_yazilir() {
        let bir = tablo().to_bytes(&metinler(&["uzunca bir metin", ""])).len();
        let iki = tablo().to_bytes(&metinler(&["uzunca bir metin", "uzunca bir metin"])).len();
        assert_eq!(bir, iki);
    }

    #[test]
    fn kesik_tablo_hata_verir() {
        let b = tablo().to_bytes(&metinler(&["Merhaba", "dünya"]));
        for n in 0..b.len() {
            assert!(Table::parse(&b[..n]).is_err(), "{n} bayt kabul edildi");
        }
    }

    #[test]
    fn sinir_disi_sayilar_hata_verir() {
        let b = tablo().to_bytes(&metinler(&["Merhaba"]));
        // 8: satır sayısı, 16: uzunluk, 24: konum
        for yer in [8, 16, 24] {
            for deger in [u64::MAX, i64::MAX as u64, 1 << 40] {
                let mut k = b.clone();
                k[yer..yer + 8].copy_from_slice(&deger.to_le_bytes());
                assert!(Table::parse(&k).is_err(), "konum {yer}, değer {deger}");
            }
        }
    }

    #[test]
    fn girdiler_sikistirilmadan_ve_sirayla_yazilir() {
        let d = tempfile::tempdir().unwrap();
        let yol = d.path().join("Аллоды metin.pak");
        let e: Entries = vec![("z.bin".into(), vec![1, 2, 3]), ("Bin/a.loc".into(), vec![0; 500])];
        write_stored(&yol, &e).unwrap();
        assert_eq!(read_entries(&yol).unwrap(), e);
        let mut z = zip::ZipArchive::new(std::fs::File::open(&yol).unwrap()).unwrap();
        for i in 0..z.len() {
            assert_eq!(z.by_index(i).unwrap().compression(), zip::CompressionMethod::Stored);
        }
    }

    #[test]
    fn olmayan_girdi_adiyla_bildirilir() {
        let d = tempfile::tempdir().unwrap();
        let yol = d.path().join("a.pak");
        paket(&yol, &[(EN, &["x"])]);
        assert!(matches!(read_lines(&yol, RU), Err(PakError::Missing(ad)) if ad == RU));
    }

    #[test]
    fn resmi_paket_kirilden_anlasilir() {
        let d = tempfile::tempdir().unwrap();
        let (ru, tr, bozuk) = (d.path().join("r"), d.path().join("t"), d.path().join("b"));
        paket(&ru, &[(RU, &["Привет", "<b>123</b>", "мир", "OK"])]);
        paket(&tr, &[(RU, &["Merhaba", "dünya", "мир"])]);
        std::fs::write(&bozuk, b"<html>").unwrap();
        assert!(is_official(&ru));
        assert!(!is_official(&tr));
        assert!(!is_official(&bozuk));
        assert!(!is_official(&d.path().join("yok")));
    }

    #[test]
    fn etiketler_kelime_sayilmaz() {
        assert!(has_words("<b>a</b>"));
        assert!(!has_words("<b>12</b> %"));
    }

    /// TRDY_PAK: gerçek Texts.pak yolu. Dosya yalnızca kopyalanır.
    #[test]
    #[ignore]
    fn gercek_dosya_gidis_donus() {
        let kaynak = std::env::var("TRDY_PAK").unwrap();
        let d = tempfile::tempdir().unwrap();
        let (a, b) = (d.path().join("a.pak"), d.path().join("b.pak"));
        std::fs::copy(kaynak, &a).unwrap();
        assert!(is_official(&a));
        let mut e = read_entries(&a).unwrap();
        for (ad, veri) in e.iter_mut().filter(|(ad, _)| ad == RU || ad == EN) {
            let t = Table::parse(&decompress(veri).unwrap()).unwrap();
            println!("{ad}: {} satır", t.lines.len());
            *veri = compress(&t.to_bytes(&t.lines));
        }
        write_stored(&b, &e).unwrap();
        for ad in [RU, EN] {
            assert!(read_lines(&a, ad).unwrap() == read_lines(&b, ad).unwrap(), "{ad} değişti");
        }
    }
}
