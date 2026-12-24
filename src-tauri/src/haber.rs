//! Oyunun resmî Rusça haberlerini alır, Türkçeye çevirir. Çevrilenler saklanır; yalnızca yeni haber çevrilir.
use std::collections::HashMap;
use std::fs;
use std::path::Path;

use regex::Regex;
use serde::{Deserialize, Serialize};

use crate::sources::{Fetch, SourceError};

pub const AKIS: &str = "https://allods.ru/newsrss.php?line=news";
const CEVIRI: &str = "https://api.mymemory.translated.net/get?langpair=ru%7Ctr&q=";
/// Çeviri hizmeti tek istekte en çok 500 bayt alır.
const PARCA: usize = 480;
const ADET: usize = 10;

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Haber {
    pub baslik: String,
    pub ozet: String,
    pub tarih: String,
    pub adres: String,
}

#[derive(Serialize, Deserialize)]
struct Kayit {
    kaynak: Haber,
    ceviri: Haber,
}

fn cozumle(s: &str) -> String {
    let s = Regex::new(r"<[^>]*>").unwrap().replace_all(s, " ");
    let s = s.replace("&lt;", "<").replace("&gt;", ">").replace("&quot;", "\"").replace("&#39;", "'").replace("&#039;", "'");
    let s = s.replace("&nbsp;", " ").replace("&laquo;", "«").replace("&raquo;", "»").replace("&mdash;", "—").replace("&amp;", "&");
    s.split_whitespace().collect::<Vec<_>>().join(" ")
}

/// Yalnızca oyunun haber sayfası tarayıcıda açılabilir.
pub fn adres_gecerli(adres: &str) -> bool {
    adres.strip_prefix("https://allods.ru/news.php?article=").is_some_and(|n| !n.is_empty() && n.bytes().all(|b| b.is_ascii_digit()))
}

pub fn oku(rss: &str) -> Vec<Haber> {
    let oge = Regex::new(r"(?s)<item>(.*?)</item>").unwrap();
    let alan = |i: &str, ad: &str| {
        let r = Regex::new(&format!(r"(?s)<{ad}>\s*(?:<!\[CDATA\[(.*?)\]\]>|(.*?))\s*</{ad}>")).unwrap();
        r.captures(i).and_then(|c| c.get(1).or(c.get(2)).map(|m| cozumle(m.as_str()))).unwrap_or_default()
    };
    oge.captures_iter(rss)
        .map(|c| {
            let i = c.get(1).unwrap().as_str();
            let tarih = chrono::DateTime::parse_from_rfc2822(&alan(i, "pubDate")).map(|t| t.format("%d.%m.%Y").to_string());
            Haber { baslik: alan(i, "title"), ozet: alan(i, "description"), tarih: tarih.unwrap_or_default(), adres: alan(i, "link") }
        })
        .filter(|h| !h.baslik.is_empty() && adres_gecerli(&h.adres))
        .take(ADET)
        .collect()
}

/// Metni sınırı aşmayan parçalara böler; önce cümle sonu, olmazsa boşluk.
fn bol(metin: &str) -> Vec<&str> {
    let (mut kalan, mut cikti) = (metin.trim(), vec![]);
    while kalan.len() > PARCA {
        let mut son = PARCA;
        while !kalan.is_char_boundary(son) {
            son -= 1;
        }
        let bas = &kalan[..son];
        let yer = bas.rfind(['.', '!', '?', '…']).map(|i| i + bas[i..].chars().next().unwrap().len_utf8());
        let yer = yer.or_else(|| bas.rfind(' ')).filter(|&i| i > 0).unwrap_or(son);
        cikti.push(kalan[..yer].trim());
        kalan = kalan[yer..].trim();
    }
    if !kalan.is_empty() {
        cikti.push(kalan);
    }
    cikti
}

fn kodla(s: &str) -> String {
    s.bytes().map(|b| if b.is_ascii_alphanumeric() { (b as char).to_string() } else { format!("%{b:02X}") }).collect()
}

fn cevir(web: &impl Fetch, metin: &str) -> Result<String, SourceError> {
    let gecersiz = || SourceError::Invalid("çeviri".into());
    let mut cikti = vec![];
    for p in bol(metin) {
        let j: serde_json::Value = serde_json::from_str(&web.text(&format!("{CEVIRI}{}", kodla(p)))?).map_err(|_| gecersiz())?;
        // Günlük hak bitince hizmet, çeviri yerine uyarı metni döndürür.
        let tamam = j["responseStatus"].as_i64() == Some(200) || j["responseStatus"].as_str() == Some("200");
        let t = j["responseData"]["translatedText"].as_str().map(cozumle).filter(|t| tamam && !t.is_empty() && !t.starts_with("MYMEMORY WARNING"));
        cikti.push(t.ok_or_else(gecersiz)?);
    }
    Ok(cikti.join(" "))
}

/// Türkçe haberler, yeniden eskiye. Ağ yoksa saklananlar döner; çevrilemeyen haber gösterilmez.
pub fn getir<F: Fetch + Sync>(web: &F, dosya: &Path) -> Result<Vec<Haber>, SourceError> {
    let eski: Vec<Kayit> = fs::read_to_string(dosya).ok().and_then(|s| serde_json::from_str(&s).ok()).unwrap_or_default();
    let saklanan = |e: Vec<Kayit>| e.into_iter().map(|k| k.ceviri).collect::<Vec<_>>();
    let kaynak = match web.text(AKIS).map(|r| oku(&r)) {
        Ok(k) if !k.is_empty() => k,
        _ if !eski.is_empty() => return Ok(saklanan(eski)),
        Ok(_) => return Err(SourceError::Invalid("haber listesi".into())),
        Err(e) => return Err(e),
    };
    let mut hazir: HashMap<String, Kayit> = eski.into_iter().map(|k| (k.kaynak.adres.clone(), k)).collect();
    let isler: Vec<(Haber, Option<Kayit>)> = kaynak.into_iter().map(|h| { let e = hazir.remove(&h.adres).filter(|k| k.kaynak == h); (h, e) }).collect();
    let mut yeni: Vec<Kayit> = vec![];
    // Hizmeti yormamak için aynı anda en çok üç haber çevrilir.
    let mut isler = isler.into_iter().peekable();
    while isler.peek().is_some() {
        let grup: Vec<_> = isler.by_ref().take(3).collect();
        yeni.extend(std::thread::scope(|s| {
            let v: Vec<_> = grup.into_iter().map(|(h, e)| s.spawn(move || e.or_else(|| {
                let ceviri = Haber { baslik: cevir(web, &h.baslik).ok()?, ozet: cevir(web, &h.ozet).ok()?, ..h.clone() };
                Some(Kayit { kaynak: h, ceviri })
            }))).collect();
            v.into_iter().filter_map(|t| t.join().ok().flatten()).collect::<Vec<_>>()
        }));
    }
    if yeni.is_empty() {
        return Err(SourceError::Invalid("çeviri".into()));
    }
    if let Ok(s) = serde_json::to_string(&yeni) {
        let _ = fs::write(dosya, s);
    }
    Ok(saklanan(yeni))
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::sync::Mutex;

    struct Sahte { rss: Option<String>, durum: &'static str, istek: Mutex<Vec<String>> }
    impl Fetch for Sahte {
        fn text(&self, url: &str) -> Result<String, SourceError> {
            self.istek.lock().unwrap().push(url.into());
            if url == AKIS {
                return self.rss.clone().ok_or(SourceError::Network("yok".into()));
            }
            Ok(format!(r#"{{"responseStatus":{},"responseData":{{"translatedText":"Güncelleme &quot;18&quot;"}}}}"#, self.durum))
        }
        fn file(&self, _: &str, _: &Path) -> Result<(), SourceError> { unreachable!() }
    }
    fn sahte(rss: Option<String>, durum: &'static str) -> Sahte { Sahte { rss, durum, istek: Mutex::default() } }
    fn oge(n: u32, baslik: &str) -> String {
        format!("<item>\n <title><![CDATA[{baslik}]]></title>\n <link><![CDATA[https://allods.ru/news.php?article={n}]]></link>\n <description><![CDATA[<b>Час</b> пробил &amp; всё]]></description>\n <pubDate><![CDATA[Thu, 24 Dec 2026 13:45:00 +0300]]></pubDate>\n</item>")
    }

    #[test]
    fn haber_listesi_okunur() {
        let v = oku(&(oge(7, "Ларцы") + &oge(8, "Обновление").replace("https://allods.ru", "https://baska.site")));
        assert_eq!(v, [Haber { baslik: "Ларцы".into(), ozet: "Час пробил & всё".into(), tarih: "24.12.2026".into(), adres: "https://allods.ru/news.php?article=7".into() }]);
    }

    #[test]
    fn yalniz_haber_sayfasi_acilir() {
        assert!(adres_gecerli("https://allods.ru/news.php?article=11719"));
        for a in ["https://allods.ru/news.php?article=", "https://allods.ru/news.php?article=1&x=2", "file:///C:/a.exe", "https://allods.ru.kotu.site/news.php?article=1"] {
            assert!(!adres_gecerli(a), "{a}");
        }
    }

    #[test]
    fn yalniz_yeni_haber_cevrilir() {
        let d = tempfile::tempdir().unwrap();
        let f = d.path().join("haberler.json");
        let ilk = getir(&sahte(Some(oge(1, "Раз")), "200"), &f).unwrap();
        assert_eq!((ilk.len(), ilk[0].baslik.as_str()), (1, "Güncelleme \"18\""));
        let w = sahte(Some(oge(2, "Два") + &oge(1, "Раз")), "200");
        let v = getir(&w, &f).unwrap();
        assert_eq!(v.iter().map(|h| h.adres.rsplit('=').next().unwrap()).collect::<Vec<_>>(), ["2", "1"]);
        assert_eq!(w.istek.lock().unwrap().len(), 3); // liste + yeni haberin başlığı ve özeti
        assert_eq!(getir(&sahte(None, "200"), &f).unwrap(), v); // ağ yok: saklananlar
    }

    #[test]
    fn hak_bitince_uyari_metni_haber_sanilmaz() {
        let d = tempfile::tempdir().unwrap();
        assert!(getir(&sahte(Some(oge(1, "Раз")), "\"429\""), &d.path().join("h.json")).is_err());
        assert!(!d.path().join("h.json").exists());
    }

    #[test]
    fn uzun_metin_sinira_gore_bolunur() {
        let m = "Очень длинное предложение про обновление игры. ".repeat(20);
        let p = bol(&m);
        assert!(p.len() > 1 && p.iter().all(|x| x.len() <= PARCA && x.ends_with('.')));
        assert_eq!(p.join(" "), m.trim());
        assert_eq!(bol(&"я".repeat(600)).concat(), "я".repeat(600));
    }
}
