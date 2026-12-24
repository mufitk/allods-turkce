//! Oyun Rusça satırdaki bir sayıyı değiştirince eski çeviride kalan sayıyı düzeltir.
//! Emin olunamayan satıra dokunulmaz.
use std::collections::{HashMap, HashSet};
use std::sync::LazyLock;

use regex::{Captures, Regex};

use crate::pak::tag_re;

macro_rules! re {
    ($ad:ident, $k:expr) => {
        static $ad: LazyLock<Regex> = LazyLock::new(|| Regex::new($k).unwrap());
    };
}
re!(HREF, r#"<t href="([0-9a-f]{16})"\s*/>"#);
re!(NUM, r"[0-9]+(?:[.,][0-9]+)*");
re!(TAG_OR_NUM, r"<[^>]*>|[0-9]+(?:[.,][0-9]+)*");
re!(RU_WORDS, r"(?i)тысяч|тыс\.|миллион|млн|полтора|половин|один|одн[аоиу]|два|две|три|четыр|пят[иь]|шест|сем[ьи]|восем|девят|десят|сто\b|\bраз|\d\s*раз|\bдо\s+\d");
re!(EN_WORDS, r"(?i)\b(one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve|twenty|thirty|forty|fifty|hundred|thousand|million|half|third|twice|double|triple|quarter)\b");
re!(ORDINAL, r"(?i)\d-[а-яё]|\d(st|nd|rd|th)\b");
re!(COMMA_GROUPS, r"^[0-9]{1,3}(,[0-9]{3})+$");
re!(DOT_GROUPS, r"^[0-9]{1,3}(\.[0-9]{3})+$");
re!(DECIMAL, r"^[0-9]+[.,]([0-9]{1,2}|[0-9]{4,})$");
re!(UNIT, r"(?i)^(?:(sec|сек)|(min|мин)|(hour|час)|(day|дн|сут))");

pub type Plan = HashMap<String, String>;

#[derive(PartialEq)]
struct Num {
    value: String,
    percent: bool,
    unit: usize,
}

fn digits(s: &str) -> bool {
    s.bytes().all(|b| b.is_ascii_digit())
}

/// Belirsiz yazımda ("3.000") `strict` ise None.
fn normal(s: &str, strict: bool) -> Option<String> {
    let int = |s: String| Some(match s.trim_start_matches('0') { "" => "0".into(), t => t.into() });
    if digits(s) {
        int(s.into())
    } else if COMMA_GROUPS.is_match(s) {
        int(s.replace(',', ""))
    } else if !strict && DOT_GROUPS.is_match(s) {
        int(s.replace('.', ""))
    } else if DECIMAL.is_match(s) {
        Some(s.replace(',', "."))
    } else {
        None
    }
}

/// Bir sözcüğün ya da başka bir sayının devamı mı?
fn continues(text: &str, at: usize) -> bool {
    text[..at].chars().next_back().is_some_and(|c| c.is_alphanumeric() || "_.,".contains(c))
}

/// Rusça satır sayıyı başka satırdan bağlantıyla alabilir: `<t href="…"/>`.
fn resolve(line: &str, table: &[String]) -> String {
    HREF.replace_all(line, |c: &Captures| {
        let id = u64::from_str_radix(&c[1], 16).unwrap().swap_bytes();
        usize::try_from(id)
            .ok()
            .and_then(|i| table.get(i))
            .map(|s| s.trim())
            .filter(|s| !s.is_empty() && digits(s))
            .unwrap_or(&c[0])
            .to_owned()
    })
    .into_owned()
}

fn numbers(line: &str) -> Option<Vec<Num>> {
    let text = tag_re().replace_all(line, " ");
    let mut out = Vec::new();
    for m in NUM.find_iter(&text).filter(|m| !continues(&text, m.start())) {
        let value = normal(m.as_str(), true)?;
        let rest = &text[m.end()..];
        // "4b", "6B6G" gibi kodlar
        if rest.starts_with(|c: char| c.is_ascii_alphabetic()) {
            return None;
        }
        let word = rest.trim_start_matches([' ', '%']);
        let unit = UNIT.captures(word).and_then(|c| (1..=4).find(|i| c.get(*i).is_some())).unwrap_or(0);
        out.push(Num { value, percent: rest.trim_start().starts_with('%'), unit });
    }
    Some(out)
}

/// Eski sayı -> yeni sayı; emin değilse None.
pub fn plan(ru: &str, en: &str, ru_all: &[String], en_all: &[String]) -> Option<Plan> {
    if en.is_empty() || ru.chars().count() > 600 || en.chars().count() > 1500 {
        return None;
    }
    if ru.starts_with("(технический") || en.starts_with("# placeholder") {
        return None;
    }
    if RU_WORDS.is_match(ru) || EN_WORDS.is_match(en) || ORDINAL.is_match(ru) || ORDINAL.is_match(en) {
        return None;
    }
    let new = numbers(&resolve(ru, ru_all))?;
    let old = numbers(&resolve(en, en_all))?;
    if new.is_empty() || new.len() != old.len() || new.len() > 8 {
        return None;
    }
    let year = |s: &str| s.parse::<u32>().is_ok_and(|n| (900..=2100).contains(&n));
    let mut map = Plan::new();
    for (o, n) in old.iter().zip(&new).filter(|(o, n)| o.value != n.value) {
        let units_differ = o.unit != 0 && n.unit != 0 && o.unit != n.unit;
        let same_value = o.value.parse::<f64>().ok() == n.value.parse::<f64>().ok();
        if o.percent != n.percent || units_differ || same_value || n.value == "0" || (year(&o.value) && year(&n.value)) {
            return None;
        }
        if map.insert(o.value.clone(), n.value.clone()).is_some_and(|eski| eski != n.value) {
            return None;
        }
    }
    // Yeni sayı eski satırda ya da eski sayı yeni satırda varsa sıra değişmiş olabilir.
    let targets: HashSet<&String> = map.values().collect();
    let mixed = old.iter().any(|o| targets.contains(&o.value)) || new.iter().any(|n| map.contains_key(&n.value));
    (!map.is_empty() && !mixed).then_some(map)
}

fn grouped(n: &str, sep: char) -> String {
    let mut out = String::new();
    for (i, c) in n.chars().enumerate() {
        if i > 0 && (n.len() - i) % 3 == 0 {
            out.push(sep);
        }
        out.push(c);
    }
    out
}

pub fn apply(text: &str, plan: &Plan) -> String {
    TAG_OR_NUM
        .replace_all(text, |c: &Captures| {
            let m = c.get(0).unwrap();
            let s = m.as_str();
            if s.starts_with('<') || continues(text, m.start()) {
                return s.to_owned();
            }
            let Some(new) = normal(s, false).and_then(|v| plan.get(&v)) else { return s.to_owned() };
            if COMMA_GROUPS.is_match(s) && digits(new) {
                grouped(new, ',')
            } else if DOT_GROUPS.is_match(s) && digits(new) {
                grouped(new, '.')
            } else if s.contains(',') {
                new.replace('.', ",")
            } else {
                new.clone()
            }
        })
        .into_owned()
}
