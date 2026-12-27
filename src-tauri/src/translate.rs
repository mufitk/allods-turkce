//! Resmî Türkçe, İngilizce ve topluluk çevirisinden oyunun okuyacağı paketi üretir.
use std::collections::{HashMap, HashSet};
use std::path::Path;
use std::sync::LazyLock;

use regex::{Captures, Regex};
use sha2::{Digest, Sha256};

use crate::pak::{compress, decompress, has_words, read_entries, read_lines, tag_re, write_stored, PakError, Table, EN, RU, TR};
use crate::sayi;

pub struct Inputs<'a> {
    pub official: &'a Path,
    pub english: &'a Path,
    pub turkish: &'a Path,
    pub own: &'a str,
    pub protected: &'a str,
    pub keep_letters: bool,
}

#[derive(Debug, Clone, PartialEq)]
pub struct Report {
    pub total: usize,
    pub translated: usize,
}

static SPACE: LazyLock<Regex> = LazyLock::new(|| Regex::new(r"\s+").unwrap());
static DIGITS: LazyLock<Regex> = LazyLock::new(|| Regex::new(r"\d+").unwrap());
static FORMAT: LazyLock<Regex> = LazyLock::new(|| Regex::new(r"(?i)^</?(html|p|br|header|body)\s*/?>$").unwrap());
static LINK: LazyLock<Regex> = LazyLock::new(|| Regex::new(r#"\b(?:href|id)\s*=\s*(?:"[^"]*"|'[^']*')"#).unwrap());
static HREF: LazyLock<Regex> = LazyLock::new(|| Regex::new(r#"\bhref="([0-9A-Fa-f]{16})""#).unwrap());
static SLOT: LazyLock<Regex> = LazyLock::new(|| Regex::new(r"\{(\d+)\}").unwrap());
/// SaveRaid eklentisinin İngilizcesini aradığı sorular
const QUESTIONS: [&str; 3] = [
    "stop searching for a group and go there immediately",
    "are you ready to go there",
    "are you ready to queue up",
];

/// Oyunun yazı tipinde ğ, ş, İ yok. Yanlış satır düzeltmelerinin (`!iz|`) anahtarı bu harflerle üretildi; değişirse kayıtlı düzeltmeler bulunamaz.
pub fn game_letters(s: &str) -> String {
    s.chars()
        .map(|c| match c {
            'ğ' => 'g',
            'Ğ' => 'G',
            'ş' => 's',
            'Ş' => 'S',
            'İ' => 'I',
            c => c,
        })
        .collect()
}

/// Oyuna yazılan harfler: yazı tipindeki ı öbür küçük harflerden kısa çizilmiş, göze batıyor.
pub fn screen_letters(s: &str) -> String {
    game_letters(s).replace('ı', "i")
}

/// Oyunun yazı tipinde ç, ö, ü dar tanımlı, sonraki harfe yapışır. Aradaki farkı yazı tipinin
/// ince (U+2009) ve kıl (U+200A) boşlukları kapatır. Kısa metinler ad olabilir: eklentiler
/// onları adıyla aradığı için değişmez.
fn spaced(s: &str) -> String {
    if tag_re().replace_all(s, "").chars().count() < 60 {
        return s.into();
    }
    let mut out = String::with_capacity(s.len() + 32);
    let mut in_tag = false;
    let mut chars = s.chars().peekable();
    while let Some(c) = chars.next() {
        out.push(c);
        in_tag = if in_tag { c != '>' } else { c == '<' };
        if in_tag || !chars.peek().is_some_and(|n| n.is_alphabetic()) {
            continue;
        }
        match c {
            'ç' | 'ö' => out.push('\u{2009}'),
            'ü' => out.push('\u{200A}'),
            _ => {}
        }
    }
    out
}

pub fn fingerprint(s: &str) -> String {
    let hash = Sha256::digest(s.replace('\r', "").as_bytes());
    hash[..8].iter().map(|b| format!("{b:02X}")).collect()
}

/// Şablondaki {n} yerine kaynağın n. etiketini koyar; her etiket tam bir kez kullanılmalıdır.
pub fn fill(template: &str, source: &str, keep: bool) -> Option<String> {
    let tags: Vec<&str> = tag_re().find_iter(source).map(|m| m.as_str()).collect();
    let newline = if source.contains("\r\n") { "\r\n" } else { "\n" };
    let text = template.replace("\\n", newline);
    let mut used = HashSet::new();
    let mut valid = true;
    let out = SLOT.replace_all(&text, |c: &Captures| {
        let n = c[1].parse::<usize>().unwrap_or(0);
        if n == 0 || n > tags.len() || !used.insert(n) {
            valid = false;
            return "";
        }
        tags[n - 1]
    });
    let out = if keep { out.into_owned() } else { screen_letters(&out) };
    (valid && used.len() == tags.len()).then_some(out)
}

/// Etiketsiz, tek boşluklu, küçük harfli hâl
fn plain(s: &str) -> String {
    let s = tag_re().replace_all(s, "").replace('\u{2019}', "'");
    SPACE.replace_all(&s, " ").trim().to_lowercase()
}

/// Bağlantı numaraları silinmiş hâl
fn unlinked(s: &str) -> String {
    HREF.replace_all(s, "href").into_owned()
}

/// Çeviride aynen bulunması gereken etiketler ve sayılar
fn shape(s: &str) -> Vec<&str> {
    let tags = tag_re().find_iter(s).map(|m| m.as_str()).filter(|t| !FORMAT.is_match(t));
    let mut v: Vec<&str> = tags.chain(DIGITS.find_iter(s).map(|m| m.as_str())).collect();
    v.sort_unstable();
    v
}

/// Kaynağın İngilizcesini oyunun satır sırasına yerleştirir.
fn align(ru: &[String], own_en: Vec<String>, src_ru: &[String], src_en: Vec<String>) -> Vec<String> {
    if ru == src_ru {
        return src_en;
    }
    let mut places: HashMap<String, Vec<usize>> = HashMap::new();
    for (i, line) in src_ru.iter().enumerate() {
        places.entry(canon(line, src_ru)).or_default().push(i);
    }
    let mut out = own_en;
    out.resize(ru.len(), String::new());
    let mut shift = 0isize;
    for (i, line) in ru.iter().enumerate() {
        let Some(list) = places.get(&canon(line, ru)).filter(|_| has_words(line)) else { continue };
        // aynı metin birden çok yerdeyse beklenen yere en yakını
        let wanted = i as isize - shift;
        let at = *list.iter().min_by_key(|p| (**p as isize - wanted).abs()).unwrap();
        if list.len() == 1 {
            shift = i as isize - at as isize;
        }
        if let Some(e) = src_en.get(at).filter(|e| !e.is_empty()).and_then(|e| carry(e, &src_ru[at], line)) {
            out[i] = e;
        }
    }
    out
}

/// İngilizcesi aynı olan satırların resmî Türkçesi
fn official_turkish(en: &[String], ru: &[String], tr: &[String], tr_en: &[String]) -> Vec<Option<String>> {
    let mut exact: HashMap<&str, (&str, &str)> = HashMap::new();
    let mut loose: HashMap<String, (&str, &str)> = HashMap::new();
    for (t, e) in tr.iter().zip(tr_en) {
        if e.is_empty() || !has_words(t) || t.trim_start().starts_with("# placeholder") {
            continue;
        }
        exact.entry(e).or_insert((t, e));
        let p = plain(e);
        if !p.is_empty() {
            loose.entry(p).or_insert((t, e));
        }
    }
    en.iter()
        .zip(ru)
        .map(|(e, r)| {
            if e.is_empty() || !(has_words(r) || has_words(e)) {
                return None;
            }
            let (t, source) = exact.get(e.as_str()).or_else(|| loose.get(&plain(e)))?;
            (shape(&unlinked(t)) == shape(&unlinked(e))).then(|| carry(t, source, e)).flatten()
        })
        .collect()
}

/// Eklentilerin adıyla tanıdığı satır mı?
fn stays_english(e: &str, names: &HashSet<&str>) -> bool {
    if e.chars().count() > 400 {
        return false;
    }
    let p = tag_re().replace_all(e, "").trim().to_lowercase();
    names.contains(p.as_str()) || p.starts_with("rhythm:") || QUESTIONS.iter().any(|q| p.contains(q))
}

/// Topluluk çevirileri. Anahtar: `!iz` yanlış resmî satır, `iz` İngilizce satır, `Riz` Rusça satır.
/// `~yanlış|doğru` satırları: her metinde düzeltilen yer adları, uzun olan önce.
fn place_names(own: &str, keep: bool) -> Vec<(String, String)> {
    let letters = |s: &str| if keep { s.to_owned() } else { screen_letters(s) };
    let mut out: Vec<_> = own
        .lines()
        .filter_map(|l| l.strip_prefix('~')?.split_once('|'))
        .map(|(wrong, right)| (letters(wrong), letters(right)))
        .collect();
    out.sort_by_key(|(wrong, _)| std::cmp::Reverse(wrong.len()));
    out
}

fn own_map(own: &str) -> HashMap<&str, &str> {
    own.trim_start_matches('\u{feff}')
        .lines()
        .filter_map(|l| l.split_once('|'))
        .filter(|(k, t)| !t.is_empty() && (k.len() == 16 || (k.len() == 17 && k.starts_with(['!', 'R']))))
        .collect()
}

/// Bağlantı numarası satır sırasıdır ve her güncellemede kayar. Numaranın yerine gösterdiği satırı koyar.
pub fn canon(s: &str, ru: &[String]) -> String {
    HREF.replace_all(s, |c: &Captures| {
        let at = u64::from_str_radix(&c[1], 16).unwrap().swap_bytes();
        let target = usize::try_from(at).ok().and_then(|i| ru.get(i)).map(|t| plain(t)).unwrap_or_default();
        format!("href=\"{target}\"")
    })
    .into_owned()
}

/// `text` içindeki bağlantıları, `from` satırındaki sıralarına göre `to` satırındakilerle değiştirir.
fn carry(text: &str, from: &str, to: &str) -> Option<String> {
    if from == to {
        return Some(text.to_owned());
    }
    let (a, b): (Vec<_>, Vec<_>) = (LINK.find_iter(from).collect(), LINK.find_iter(to).collect());
    if a.len() != b.len() {
        return None;
    }
    let mut valid = true;
    let out = LINK.replace_all(text, |c: &Captures| match a.iter().position(|m| m.as_str() == &c[0]) {
        Some(i) => b[i].as_str(),
        None => {
            valid = false;
            ""
        }
    });
    valid.then(|| out.into_owned())
}

pub struct Line {
    pub ru: String,
    pub en: String,
    /// None: çevirisi yok
    pub turkish: Option<String>,
    /// Eklentiler için bilerek İngilizce
    pub kept: bool,
    /// Oyuna yazılacak metin
    pub text: String,
    /// Kullanılan topluluk çevirisi: (dosyadaki anahtar, güncellemeden etkilenmeyen anahtar)
    pub own: Option<(String, String)>,
}

pub fn lines(i: &Inputs) -> Result<Vec<Line>, PakError> {
    let ru = read_lines(i.official, RU)?;
    let en = align(&ru, read_lines(i.official, EN)?, &read_lines(i.english, RU)?, read_lines(i.english, EN)?);
    let official = official_turkish(&en, &ru, &read_lines(i.turkish, TR)?, &read_lines(i.turkish, EN)?);
    let names: HashSet<&str> = i.protected.trim_start_matches('\u{feff}').lines().collect();
    let own = own_map(i.own);
    // Önce satırın kendisi, sonra bağlantı numaralarından arınmış hâli aranır.
    let find = |prefix: &str, parts: &[&str]| {
        let id = |p: Vec<String>| format!("{prefix}{}", fingerprint(&p.join("\n")));
        let exact = id(parts.iter().map(|p| p.to_string()).collect());
        let steady = id(parts.iter().map(|p| canon(p, &ru)).collect());
        let (key, text) = own.get_key_value(exact.as_str()).or_else(|| own.get_key_value(steady.as_str()))?;
        Some((*text, (key.to_string(), steady)))
    };

    let places = place_names(i.own, i.keep_letters);

    let mut lines = Vec::with_capacity(ru.len());
    for (n, ((e, r), t)) in en.iter().zip(&ru).zip(official).enumerate() {
        let kept = stays_english(e, &names);
        let mut turkish = t.filter(|_| !kept);
        let mut used = None;
        if !e.is_empty() && e.chars().count() <= 1500 {
            let wrong = game_letters(turkish.as_deref().unwrap_or(""));
            // Aynı metin başka yerde başka anlama gelebilir: önce komşu satırlarıyla birlikte aranır.
            let near = |at: Option<usize>| at.and_then(|at| ru.get(at)).map_or("", |s| s.as_str());
            let placed = find("!", &[e, r, &wrong, near(n.checked_sub(1)), near(Some(n + 1))]);
            if let Some((s, keys)) = placed.or_else(|| find("!", &[e, r, &wrong])) {
                if let Some(fixed) = fill(s, e, i.keep_letters) {
                    turkish = Some(fixed);
                    used = Some(keys);
                }
            }
        }
        let numbers = sayi::plan(r, e, &ru, &en);
        let current = |s: String| numbers.as_ref().map_or(s.clone(), |p| sayi::apply(&s, p));
        let letters = |s: String| if i.keep_letters { s } else { screen_letters(&s) };

        let mut text = turkish.filter(|t| t != e).map(|t| letters(current(t)));
        // Çevrilmemiş satır: önce Rusçaya, sonra İngilizceye bağlı topluluk çevirisi
        for (prefix, line) in [("R", r), ("", e)] {
            if text.is_some() || line.is_empty() {
                continue;
            }
            if let Some((s, keys)) = find(prefix, &[line]) {
                text = fill(s, line, i.keep_letters).map(|t| if prefix == "R" { t } else { current(t) });
                used = text.is_some().then_some(keys);
            }
        }
        if let Some(t) = &mut text {
            for (wrong, right) in &places {
                if t.contains(wrong.as_str()) {
                    *t = t.replace(wrong.as_str(), right);
                }
            }
        }
        let shown = text.clone().unwrap_or_else(|| if e.is_empty() { r.clone() } else { current(e.clone()) });
        lines.push(Line { ru: r.clone(), en: e.clone(), turkish: text, kept, text: shown, own: used });
    }
    Ok(lines)
}

pub fn build(i: &Inputs, out: &Path) -> Result<Report, PakError> {
    let lines = lines(i)?;
    let texts: Vec<String> = lines.iter().map(|l| if l.turkish.is_some() { spaced(&l.text) } else { l.text.clone() }).collect();

    let mut entries = read_entries(i.official)?;
    let position = |name: &str| entries.iter().position(|(n, _)| n == name).ok_or_else(|| PakError::Missing(name.into()));
    let (ru_at, en_at) = (position(RU)?, position(EN)?);
    let table = Table::parse(&decompress(&entries[en_at].1)?)?;
    // Oyun Rusça girdisini okur: Türkçe oraya, Rusça İngilizce girdisine gider.
    entries[en_at].1 = std::mem::replace(&mut entries[ru_at].1, compress(&table.to_bytes(&texts)));
    write_stored(out, &entries)?;
    Ok(Report {
        total: lines.iter().filter(|l| has_words(&l.ru)).count(),
        translated: lines.iter().filter(|l| l.turkish.is_some()).count(),
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::pak::{read_lines, test_yardim::paket, EN, RU, TR};

    struct Dunya<'a> {
        ru: &'a [&'a str],
        en: &'a [&'a str],
        src_ru: &'a [&'a str],
        src_en: &'a [&'a str],
        tr: &'a [&'a str],
        tr_en: &'a [&'a str],
        own: String,
        protected: &'a str,
    }

    impl Dunya<'_> {
        /// (oyunun okuduğu satırlar, İngilizce girdisindeki satırlar)
        fn uret(&self) -> (Vec<String>, Vec<String>) {
            let d = tempfile::tempdir().unwrap();
            let y = |a: &str| d.path().join(a);
            paket(&y("o"), &[(EN, self.en), (RU, self.ru)]);
            paket(&y("e"), &[(EN, self.src_en), (RU, self.src_ru)]);
            paket(&y("t"), &[(EN, self.tr_en), (TR, self.tr)]);
            let g = Inputs {
                official: &y("o"), english: &y("e"), turkish: &y("t"),
                own: &self.own, protected: self.protected, keep_letters: true,
            };
            build(&g, &y("s")).unwrap();
            (read_lines(&y("s"), RU).unwrap(), read_lines(&y("s"), EN).unwrap())
        }
    }

    /// Tek satırlık dünya
    fn tek(ru: &str, en: &str, tr: &str, tr_en: &str, own: String, protected: &str) -> String {
        Dunya { ru: &[ru], en: &[""], src_ru: &[ru], src_en: &[en], tr: &[tr], tr_en: &[tr_en], own, protected }
            .uret().0.remove(0)
    }

    #[test]
    fn oyunda_olmayan_harfler() {
        assert_eq!(game_letters("ğĞşŞİıç"), "gGsSIıç");
        assert_eq!(screen_letters("ğĞşŞİı çÇöÖüÜ Привет"), "gGsSIi çÇöÖüÜ Привет");
    }

    #[test]
    fn uzun_metinde_dar_harflerin_yani_acilir() {
        let uzun = "Büyücü <a t=\"çö\">gölü</a> geçerken üç köyü ve ormandan çıkmasını gösterir; aç, öç.";
        assert_eq!(
            spaced(uzun),
            "Bü\u{200A}yü\u{200A}cü <a t=\"çö\">gö\u{2009}lü</a> geç\u{2009}erken ü\u{200A}ç kö\u{2009}yü ve ormandan ç\u{2009}ıkmasını gö\u{2009}sterir; aç, ö\u{2009}ç."
        );
        // Adlar değişmez: eklentiler onları adıyla arar
        assert_eq!(spaced("Gölge Büyücüsü"), "Gölge Büyücüsü");
    }

    #[test]
    fn yalniz_yazi_tipinde_olmayan_harfler_degisir() {
        let iz = fingerprint("Yes\nДа\nYanlıs çözüm");
        let sonuc = |own: String, tr: &str| {
            let d = tempfile::tempdir().unwrap();
            let y = |a: &str| d.path().join(a);
            paket(&y("r"), &[(RU, &["Да"]), (EN, &[""])]);
            paket(&y("i"), &[(RU, &["Да"]), (EN, &["Yes"])]);
            paket(&y("t"), &[(TR, &[tr]), (EN, &["Yes"])]);
            let g = Inputs { official: &y("r"), english: &y("i"), turkish: &y("t"), own: &own, protected: "", keep_letters: false };
            lines(&g).unwrap().remove(0).text
        };
        assert_eq!(sonuc(String::new(), "Kılıcı çöz, büyüğü seç"), "Kilici çöz, büyügü seç");
        assert_eq!(sonuc(format!("!{iz}|Doğru ışık"), "Yanlış çözüm"), "Dogru isik");
    }

    #[test]
    fn duzeltme_komsu_satirlara_gore_secilir() {
        let d = tempfile::tempdir().unwrap();
        let y = |a: &str| d.path().join(a);
        let ru = ["Отряды", "Нет", "Да", "Нет"];
        paket(&y("r"), &[(RU, &ru), (EN, &["", "", "", ""])]);
        paket(&y("i"), &[(RU, &ru), (EN, &["Raids", "None", "Yes", "None"])]);
        paket(&y("t"), &[(TR, &["Baskınlar", "Yok", "Evet"]), (EN, &["Raids", "None", "Yes"])]);
        let sonuc = |own: String| -> Vec<String> {
            let g = Inputs { official: &y("r"), english: &y("i"), turkish: &y("t"), own: &own, protected: "", keep_letters: true };
            lines(&g).unwrap().into_iter().map(|l| l.text).collect()
        };
        let yer = format!("!{}|İptal", fingerprint("None\nНет\nYok\nОтряды\nДа"));
        assert_eq!(sonuc(yer.clone()), ["Baskınlar", "İptal", "Evet", "Yok"]);
        let genel = format!("!{}|Hiçbiri", fingerprint("None\nНет\nYok"));
        assert_eq!(sonuc(format!("{genel}\n{yer}")), ["Baskınlar", "İptal", "Evet", "Hiçbiri"]);
    }

    #[test]
    fn parmak_izi_satir_sonundan_etkilenmez() {
        assert_eq!(fingerprint("a\r\nb"), fingerprint("a\nb"));
        assert_eq!(fingerprint("abc"), "BA7816BF8F01CFEA");
    }

    #[test]
    fn sablon_her_etiketi_bir_kez_kullanir() {
        let y = |t, k| fill(t, k, true);
        assert_eq!(y("{1}Evet{2}", "<b>Yes</b>").as_deref(), Some("<b>Evet</b>"));
        assert_eq!(y("{1}Evet", "<b>Yes</b>"), None);
        assert_eq!(y("{1}{1}", "<b>Yes</b>"), None);
        assert_eq!(y("{3}{1}", "<b>Yes</b>"), None);
        assert_eq!(y("a\\nb", "x\r\ny").as_deref(), Some("a\r\nb"));
        assert_eq!(fill("ş", "x", false).as_deref(), Some("s"));
    }

    #[test]
    fn kayan_rusca_hizalanir_ve_rusca_tablo_tasinir() {
        let (r, e) = Dunya {
            ru: &["Новый", "Да", "Нет"], en: &["New", "", ""],
            src_ru: &["Да", "Нет"], src_en: &["Yes", "No"],
            tr: &["Evet", "Yeni"], tr_en: &["Yes", "New"],
            own: String::new(), protected: "",
        }.uret();
        assert_eq!(r, ["Yeni", "Evet", "No"]);
        assert_eq!(e, ["Новый", "Да", "Нет"]);
    }

    #[test]
    fn sadelestirilmis_ingilizce_de_eslesir() {
        assert_eq!(tek("Да", "Yes  Sir", "Evet efendim", "yes sir", String::new(), ""), "Evet efendim");
    }

    #[test]
    fn sayisi_ya_da_etiketi_degisen_resmi_ceviri_alinmaz() {
        assert_eq!(tek("Убей <x/>", "Kill <x/>", "Öldür", "Kill", String::new(), ""), "Kill <x/>");
        assert_eq!(tek("Да", "Kill 5", "Öldür 4", "Kill 5", String::new(), ""), "Kill 5");
    }

    #[test]
    fn yanlis_yer_adi_her_metinde_duzelir() {
        let own = "~Beyaz Vaha|Beyaz Ova\n~Beyaz Vaha'ya|Beyaz Ova'ya dogru".to_string();
        assert_eq!(tek("В пустошь", "To the desert", "Beyaz Vaha'ya git, Beyaz Vaha güzel", "To the desert", own, ""), "Beyaz Ova'ya dogru git, Beyaz Ova güzel");
    }

    #[test]
    fn korunan_ad_ve_sorular_ingilizce_kalir() {
        assert_eq!(tek("Удар", "<b>Agony</b>", "<b>Izdırap</b>", "<b>Agony</b>", String::new(), "agony\r\n"), "<b>Agony</b>");
        let soru = "Are you ready to queue up?";
        assert_eq!(tek("Да", soru, "Hazır mısın?", soru, String::new(), ""), soru);
    }

    #[test]
    fn yanlis_satir_duzeltilir() {
        let iz = fingerprint("Yes\nДа\nHayir");
        assert_eq!(tek("Да", "Yes", "Hayir", "Yes", format!("!{iz}|Evet\r\n"), ""), "Evet");
    }

    #[test]
    fn topluluk_cevirisi_ingilizce_ve_rusca_satira_baglanir() {
        let e = format!("{}|İngilizceden", fingerprint("Yes"));
        let r = format!("R{}|Rusçadan", fingerprint("Да"));
        assert_eq!(tek("Да", "Yes", "x", "y", e.clone(), ""), "İngilizceden");
        assert_eq!(tek("Да", "Yes", "x", "y", format!("{e}\n{r}"), ""), "Rusçadan");
        assert_eq!(tek("Да", "Yes", "Yes", "Yes", r.clone(), ""), "Rusçadan");
        assert_eq!(tek("Да", "Yes", "Evet", "Yes", r, ""), "Evet");
    }

    #[test]
    fn baglantilar_guncel_satirdan_alinir() {
        let en = r#"<a href="7">Yes</a>"#;
        assert_eq!(tek("Да", en, r#"{1}Evet{2}"#, "y", format!("{}|{{1}}Evet{{2}}", fingerprint(en)), ""), r#"<a href="7">Evet</a>"#);
    }

    #[test]
    fn eski_sayi_ruscadaki_guncel_sayiyla_degisir() {
        assert_eq!(tek("Убито: 8", "Killed: 20", "Öldürülen: 20", "Killed: 20", String::new(), ""), "Öldürülen: 8");
        assert_eq!(tek("Убито: 8", "Killed: 20", "x", "y", String::new(), ""), "Killed: 8");
        // birim ya da yüzde farklıysa dokunulmaz
        assert_eq!(tek("Урон 8%", "Damage 20", "x", "y", String::new(), ""), "Damage 20");
        assert_eq!(tek("8 мин", "20 sec", "x", "y", String::new(), ""), "20 sec");
        assert_eq!(tek("две: 8", "two: 20", "x", "y", String::new(), ""), "two: 20");
    }

    /// TRDY_PAK: temiz Texts.pak, TRDY_KAYNAK: `indir` örneğinin klasörü. Yalnızca okunurlar.
    #[test]
    #[ignore]
    fn gercek_uretim() {
        let pak = std::path::PathBuf::from(std::env::var("TRDY_PAK").unwrap());
        let k = std::path::PathBuf::from(std::env::var("TRDY_KAYNAK").unwrap());
        let d = tempfile::tempdir().unwrap();
        let out = d.path().join("s.pak");
        let g = Inputs {
            official: &pak,
            english: &k.join("ingilizce_kaynak.pak"),
            turkish: &k.join("turkce_kaynak.pak"),
            own: crate::TOPLULUK,
            protected: crate::KORUNAN,
            keep_letters: false,
        };
        let r = build(&g, &out).unwrap();
        println!("{} / {} satır Türkçe", r.translated, r.total);
        assert!(r.translated * 10 > r.total * 9);
        assert!(read_lines(&out, EN).unwrap() == read_lines(&pak, RU).unwrap());
        let satirlar = read_lines(&out, RU).unwrap();
        for z in ["Kumaş Zırh", "Deri Zırh", "Plaka Zırh"] {
            assert!(satirlar.iter().any(|s| *s == screen_letters(z)), "{z}");
        }
        let bozuk = lines(&g).unwrap().into_iter().filter_map(|l| l.turkish).find(|t| t.contains(['ğ', 'Ğ', 'ı', 'İ', 'ş', 'Ş']));
        assert_eq!(bozuk, None);
        // Başvuru penceresinin düğmeleri; aynı metnin öbür yerleri değişmez
        let ruslar = read_lines(&pak, RU).unwrap();
        let yer = (1..ruslar.len()).find(|&n| ruslar[n - 1] == "Отряды" && ruslar[n] == "Нет" && ruslar[n + 1] == "Да").unwrap();
        assert_eq!((satirlar[yer].as_str(), satirlar[yer + 1].as_str()), ("Iptal", "OK"));
        let kac = |ru: &str, tr: &str| ruslar.iter().zip(&satirlar).filter(|(r, s)| *r == ru && *s == tr).count();
        assert_eq!((kac("Да", "OK"), kac("Нет", "Iptal")), (1, 1));
        assert!(kac("Да", "Evet") > 5 && kac("Нет", "Yok") >= 2 && kac("Отмена", "Iptal") > 15);
        let eski = ["Evet, istiyorum", "Gidiyoruz...", "Siginaga gir", "Satiyorum"];
        for ru in ["Да", "Отмена", "Уйти", "Вход", "Войти", "Продажа", "Прочее"] {
            assert!(eski.iter().chain(&["Geri Dön", "Kusursuz"]).all(|t| kac(ru, t) == 0), "{ru}");
        }
        assert_eq!((kac("Покинуть", "Ayril"), kac("Покинуть", "Gidiyoruz...")), (4, 0));
        assert_eq!((kac("Наружу", "Disari çik"), kac("Наружу", "Yabanci")), (1, 0));
        assert_eq!(kac("Вы хотите покинуть игру?", "Dikkat!"), 0);
        // Harita adları: hem haritada hem görev metinlerinde
        for (ru, tr) in [("Фирезовка", "Firezovka"), ("Лагерь Лиги", "Ittifak Kampi"), ("Белая пустошь", "Beyaz Ova"), ("Астральная топь", "Astral Bataklik"), ("Шахта", "Maden"), ("Варварское снадобье беспощадности", "Barbar Vahset Iksiri"), ("Королевский тоник ярости", "Kraliyet Öfke Tonigi"), ("Астральный топаз", "Astral Topaz"), ("Осколки астрального драгоценного камня", "Astral Degerli Tas Parçalari")] {
            assert!(kac(ru, tr) > 0, "{ru}");
        }
        for yanlis in ["Firezköy", "Beyaz Vaha", "Içme Suyu Adasi", "Ornitolog Çaliligi", "Valuras kaderi", "Zagadan"] {
            assert!(!satirlar.iter().any(|s| s.replace(['\u{2009}', '\u{200A}'], "").contains(yanlis)), "{yanlis}");
        }
        assert_eq!((kac("Выйти в меню", "Menüye çik"), kac("Выйти в меню", "Dikkat!")), (1, 0));
        let acik = satirlar.iter().filter(|s| s.contains('\u{2009}')).count();
        println!("aralığı açılan satır: {acik}");
        assert!(acik > 10_000);
        assert!(!satirlar.iter().any(|s| s.contains('\u{2009}') && tag_re().replace_all(s, "").chars().count() < 60));
    }

    #[test]
    fn guncellemede_kayan_baglantilar_ceviriyi_bozmaz() {
        let (alti, bir, sifir) = ("0600000000000000", "0100000000000000", "0000000000000000");
        let bag = |on: &str, h: &str, son: &str| format!("{on}<t href=\"{h}\"/>{son}");
        let s = Dunya {
            ru: &["новое", "Меч", &bag("Взять ", bir, "")],
            en: &[""],
            src_ru: &["Меч", &bag("Взять ", sifir, "")],
            src_en: &["Sword", &bag("Take ", sifir, " now")],
            tr: &[&bag("Şimdi ", alti, " al")],
            tr_en: &[&bag("Take ", alti, " now")],
            own: String::new(),
            protected: "",
        }
        .uret()
        .0;
        assert_eq!(s[2], bag("Şimdi ", bir, " al"));
    }

    #[test]
    fn topluluk_cevirisi_kayan_baglantiyla_da_bulunur() {
        let eski: Vec<String> = ["Меч", "Щит", "Дай <t href=\"0000000000000000\"/>"].map(String::from).into();
        let own = format!("R{}|{{1}} ver", fingerprint(&canon(&eski[2], &eski)));
        let s = Dunya {
            ru: &["новое", "Меч", "Щит", "Дай <t href=\"0100000000000000\"/>", "Дай <t href=\"0200000000000000\"/>"],
            en: &[""],
            src_ru: &["x"],
            src_en: &["x"],
            tr: &["x"],
            tr_en: &["x"],
            own,
            protected: "",
        }
        .uret()
        .0;
        assert_eq!(s[3], "<t href=\"0100000000000000\"/> ver");
        // Başka satırı gösteren aynı cümle bu çeviriyi almaz.
        assert!(!s[4].contains("ver"), "{}", s[4]);
    }

    #[test]
    fn hicbir_cevirisi_olmayan_satir_rusca_kalir() {
        assert_eq!(tek("Новое", "", "x", "y", String::new(), ""), "Новое");
    }
}
