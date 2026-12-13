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
}
