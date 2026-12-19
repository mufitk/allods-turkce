using System; using System.Collections.Generic; using System.IO; using System.Linq; using System.Security.Cryptography; using System.Text;
// Resmi Turkce satirlari oyunun satirlarina yerlestirir. Hangi Turkce satirin nereye gittigi veri\esleme.txt dosyasindadir;
// orada oyun metni yoktur, yalnizca satirlarin parmak izleri (6 bayt) vardir. Metnin kendisi MY.GAMES'in resmi dosyasindan gelir.
// 1. satir: Turkce parmak izleri. 2. satir: Rusca parmak izi + Turkce sira no (3 bayt). 3. satir: ayni sey Ingilizce ile.
public static class AllodsMap {
  const int Size = 6;
  static readonly SHA256 Sha = SHA256.Create();
  public static long Id(string s) { return Read(Sha.ComputeHash(Encoding.UTF8.GetBytes(s)), 0, Size); }
  static long Read(byte[] b, int at, int size) { long v = 0; for (int i = 0; i < size; i++) v = v << 8 | b[at + i]; return v; }

  static readonly System.Text.RegularExpressions.Regex TagRe = new System.Text.RegularExpressions.Regex("<[^>]*>");
  public static bool Real(string s) { return TagRe.Replace(s, "").Any(char.IsLetter); }

  static Dictionary<long, string> Keys(byte[] data, string[] texts) {
    var r = new Dictionary<long, string>();
    for (int at = 0; at < data.Length; at += Size + 3) { string t = texts[(int)Read(data, at + Size, 3)]; if (t != null) r[Read(data, at, Size)] = t; }
    return r;
  }

  // Donus: oyunun her satiri icin Turkce (bulunamayanlar null). found: tablodaki Turkce satirlarin yuzde kaci tr icinde var
  public static string[] Apply(string[] table, string[] tr, string[] russian, string[] english, out double found, out string info) {
    var byId = new Dictionary<long, string>(); foreach (string t in tr) if (t.Length > 0) byId[Id(t)] = t;
    byte[] ids = Convert.FromBase64String(table[0]); var texts = new string[ids.Length / Size]; int have = 0;
    for (int i = 0; i < texts.Length; i++) if (byId.TryGetValue(Read(ids, i * Size, Size), out texts[i])) have++;
    var byRu = Keys(Convert.FromBase64String(table[1]), texts); var byEn = Keys(Convert.FromBase64String(table[2]), texts);
    var result = new string[russian.Length]; int real = 0, covered = 0;
    for (int k = 0; k < russian.Length; k++) {
      string en = k < english.Length ? english[k] : "", t;
      if (!Real(russian[k]) && !Real(en)) continue;
      real++;
      if (byRu.TryGetValue(Id(russian[k]), out t) || (en.Length > 0 && byEn.TryGetValue(Id(en), out t))) { result[k] = t; covered++; }
    }
    found = 100.0 * have / Math.Max(1, texts.Length);
    info = "esleme: Turkce satirlarin %" + found.ToString("0.0") + "'i bulundu, " + covered + " / " + real + " satir";
    return result;
  }

  // Yeni (64 bit) Turk istemcisi: Texts.pak icinde Turkce (pack.tr.loc) ve ayni sirada Ingilizce (pack.eng_eu.loc) var.
  // Oyunun Ingilizce satiri Turk istemcisindeki Ingilizce satirla ayniysa onun Turkcesi alinir. Parmak izi tablosu gerekmez.
  // Sayilar ve ozel etiketler (bicim etiketleri haric) iki satirda ayni degilse ceviri alinmaz: guncellemede degismis satirdir.
  // found: oyunun gercek satirlarinin yuzde kaci Turkce
  static readonly System.Text.RegularExpressions.Regex SpaceRe = new System.Text.RegularExpressions.Regex("\\s+");
  static readonly System.Text.RegularExpressions.Regex DigitRe = new System.Text.RegularExpressions.Regex("\\d+");
  static readonly System.Text.RegularExpressions.Regex FormatRe = new System.Text.RegularExpressions.Regex("^</?(html|p|br|header|body)\\s*/?>$", System.Text.RegularExpressions.RegexOptions.IgnoreCase);
  public static string Plain(string s) { return SpaceRe.Replace(TagRe.Replace(s, "").Replace('\u2019', '\''), " ").Trim().ToLowerInvariant(); }
  public static string Shape(string s) {
    var l = new List<string>();
    foreach (System.Text.RegularExpressions.Match m in TagRe.Matches(s)) if (!FormatRe.IsMatch(m.Value)) l.Add(m.Value);
    foreach (System.Text.RegularExpressions.Match m in DigitRe.Matches(s)) l.Add(m.Value);
    l.Sort(StringComparer.Ordinal); return string.Join("|", l);
  }

  public static string[] ApplyEnglish(string[] trText, string[] trEnglish, string[] russian, string[] english, out double found, out string info) {
    var exact = new Dictionary<string, string>(StringComparer.Ordinal); var loose = new Dictionary<string, string>(StringComparer.Ordinal);
    for (int i = 0; i < trText.Length && i < trEnglish.Length; i++) {
      string t = trText[i], e = trEnglish[i];
      if (e.Length == 0 || !Real(t) || t.TrimStart().StartsWith("# placeholder")) continue;
      if (!exact.ContainsKey(e)) exact[e] = t;
      string p = Plain(e); if (p.Length > 0 && !loose.ContainsKey(p)) loose[p] = t;
    }
    var result = new string[russian.Length]; int real = 0, covered = 0, changed = 0;
    for (int k = 0; k < russian.Length; k++) {
      string en = k < english.Length ? english[k] : "", t;
      if (!Real(russian[k]) && !Real(en)) continue;
      real++;
      if (en.Length == 0 || !(exact.TryGetValue(en, out t) || loose.TryGetValue(Plain(en), out t))) continue;
      if (Shape(t) != Shape(en)) { changed++; continue; }
      result[k] = t; covered++;
    }
    found = 100.0 * covered / Math.Max(1, real);
    info = "Ingilizce ile esleme: " + covered + " / " + real + " satir (%" + found.ToString("0.0") + "), sayisi/etiketi degismis: " + changed;
    return result;
  }
}
