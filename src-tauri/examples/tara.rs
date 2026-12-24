//! Çevrilmemiş satırları listeler: `cargo run --example tara -- RESMI.pak INGILIZCE.pak TURKCE.pak CIKTI.jsonl`
//! Çıktı oyun metni içerir, projeye konmaz.
use std::{env, fs, path::Path};

use tr_dil_yamasi_lib::{pak::has_words, translate::{fingerprint, lines, Inputs}, KORUNAN, TOPLULUK};

fn main() {
    let a: Vec<String> = env::args().collect();
    let own = env::var("EK").map(|p| fs::read_to_string(p).unwrap()).unwrap_or(TOPLULUK.into());
    let i = Inputs { official: Path::new(&a[1]), english: Path::new(&a[2]), turkish: Path::new(&a[3]), own: &own, protected: KORUNAN, keep_letters: true };
    let all = lines(&i).unwrap();
    let real = all.iter().filter(|l| has_words(&l.ru)).count();
    let mut out = String::new();
    let (mut missing, mut kept) = (0, 0);
    for (n, l) in all.iter().enumerate().filter(|(_, l)| has_words(&l.ru)) {
        kept += (l.turkish.is_none() && l.kept) as usize;
        missing += (l.turkish.is_none() && !l.kept) as usize;
        let hal = match (&l.turkish, l.kept) { (Some(_), _) => "tr", (_, true) => "korunan", _ => "eksik" };
        out += &serde_json::json!({"n": n, "iz": format!("R{}", fingerprint(&l.ru)), "hal": hal, "ru": l.ru, "en": l.en, "tr": l.turkish}).to_string();
        out.push('\n');
    }
    fs::write(&a[4], out).unwrap();
    // TASI=dosya: kullanılan topluluk çevirilerini güncellemeden etkilenmeyen anahtarla yazar
    if let Ok(to) = env::var("TASI") {
        let texts: std::collections::HashMap<&str, &str> = own.lines().filter_map(|l| l.split_once('|')).collect();
        let moved: std::collections::BTreeSet<String> = all
            .iter()
            .filter_map(|l| l.own.as_ref())
            .filter(|(old, new)| old != new && !texts.contains_key(new.as_str()))
            .map(|(old, new)| format!("{new}|{}\n", texts[old.as_str()]))
            .collect();
        println!("taşınan {}", moved.len());
        fs::write(to, moved.into_iter().collect::<String>()).unwrap();
    }
    println!("satır {real}, bilerek İngilizce {kept}, eksik {missing}");
}
