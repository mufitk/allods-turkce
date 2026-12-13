using System; using System.Collections.Generic; using System.Text; using System.Linq; using System.IO;
// Hizalanmis Turkce satirlari RU istemcisinin satirlarina aktarir: once Rusca metinle, sonra Ingilizce metinle eslestirir.
public static class AllodsMap {
  static Dictionary<string, string> Build(string[] keys, string[] tr, int[] map) {
    var votes = new Dictionary<string, Dictionary<string, int>>(StringComparer.Ordinal);
    for (int i = 0; i < map.Length; i++) {
      int j = map[i]; if (j < 0 || j >= keys.Length) continue;
      string k = keys[j]; if (k.Length == 0) continue;
      Dictionary<string, int> d; if (!votes.TryGetValue(k, out d)) votes[k] = d = new Dictionary<string, int>(StringComparer.Ordinal);
      int c; d.TryGetValue(tr[i], out c); d[tr[i]] = c + 1;
    }
    var r = new Dictionary<string, string>(StringComparer.Ordinal);
    foreach (var kv in votes) r[kv.Key] = kv.Value.OrderByDescending(x => x.Value).First().Key;
    return r;
  }
  static readonly System.Text.RegularExpressions.Regex TagRe = new System.Text.RegularExpressions.Regex("<[^>]*>");
  static bool Real(string s) { return TagRe.Replace(s, "").Any(char.IsLetter); }

  // Donus: RU istemcisi icin Turkce satirlar (bulunamayanlar null)
  public static string[] Apply(string[] tr, int[] map, string[] trcRu, string[] trcEn, string[] ruRu, string[] ruEn, out string info) {
    var byRu = Build(trcRu, tr, map); var byEn = Build(trcEn, tr, map);
    var outp = new string[ruRu.Length]; int real = 0, viaRu = 0, viaEn = 0, words = 0, missWords = 0;
    for (int k = 0; k < ruRu.Length; k++) {
      string en = k < ruEn.Length ? ruEn[k] : "";
      if (!Real(ruRu[k]) && !Real(en)) continue;
      real++;
      string t;
      if (byRu.TryGetValue(ruRu[k], out t)) { outp[k] = t; viaRu++; }
      else if (en.Length > 0 && byEn.TryGetValue(en, out t)) { outp[k] = t; viaEn++; }
      else missWords += en.Split(new[] { ' ' }, StringSplitOptions.RemoveEmptyEntries).Length;
      words += en.Split(new[] { ' ' }, StringSplitOptions.RemoveEmptyEntries).Length;
    }
    info = "ruClientTextLines=" + real + " viaRu=" + viaRu + " viaEn=" + viaEn + " covered=" + (viaRu + viaEn) + " (" + (100.0 * (viaRu + viaEn) / real).ToString("0.0") + "%) words=" + words + " missingWords=" + missWords;
    return outp;
  }
}
