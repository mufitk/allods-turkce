using System; using System.Collections.Generic; using System.Text.RegularExpressions;
// Bir ceviri satirinin Ingilizce satirla uyumunu puanlar (etiketler, sayilar, uzunluk, ozel adlar).
public static class AllodsAlign {
  static readonly Regex SigRe = new Regex("<[^>]*>|\\d+|%\\w", RegexOptions.Compiled);
  static readonly Regex NameRe = new Regex("\\b[A-Z][a-z]{3,}\\b", RegexOptions.Compiled);
  static readonly Regex Cyr = new Regex("[\\u0400-\\u04FF]", RegexOptions.Compiled);
  public static string Sig(string s) {
    var l = new List<string>(); foreach (Match m in SigRe.Matches(s)) l.Add(m.Value);
    l.Sort(StringComparer.Ordinal); return string.Join("|", l);
  }
  static HashSet<string> Names(string s) { var h = new HashSet<string>(); foreach (Match m in NameRe.Matches(s)) h.Add(m.Value); return h; }

  public static double Score(string a, string b, string sa, string sb) {
    if (a.Length == 0 && b.Length == 0) return 0.5;
    if (a.Length == 0 || b.Length == 0) return -1;
    if (a == b) return 3;
    double sc = 0;
    if (sa.Length > 0 || sb.Length > 0) { if (sa == sb) sc += 1.5; else sc -= 1; }
    if (Cyr.IsMatch(b) && !Cyr.IsMatch(a)) sc -= 0.2; // EN satiri cevrilmemis olabilir
    double r = (double)a.Length / b.Length;
    if (r > 0.6 && r < 1.9) sc += 0.4; else if (r < 0.35 || r > 3) sc -= 0.8;
    var na = Names(b); if (na.Count > 0) { int hit = 0; foreach (var n in na) if (a.Contains(n)) hit++; sc += 1.2 * hit / na.Count; }
    return sc;
  }
}
