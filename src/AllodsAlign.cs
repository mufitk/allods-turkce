using System; using System.Collections.Generic; using System.Text; using System.Text.RegularExpressions; using System.Linq;
// Turkce (eski surum) satirlari TR istemcisinin Ingilizce satirlariyla hizalar (patience diff + aralarda DP).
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

  // Donus: tr indeksi -> en indeksi (eslesmeyen -1)
  public static int[] Align(string[] tr, string[] en, out string info) {
    int n = tr.Length, m = en.Length;
    var stS = new string[n]; var enS = new string[m];
    for (int i = 0; i < n; i++) stS[i] = Sig(tr[i]);
    for (int j = 0; j < m; j++) enS[j] = Sig(en[j]);
    // anahtar: birebir ayni metin, ya da bos olmayan imza
    Func<string, string, string> key = (t, s) => t.Length == 0 ? null : (s.Length >= 6 ? "S:" + s : null);
    var cntT = new Dictionary<string, int>(); var posT = new Dictionary<string, int>();
    var cntE = new Dictionary<string, int>(); var posE = new Dictionary<string, int>();
    var exactE = new Dictionary<string, int>(); var exactEc = new Dictionary<string, int>();
    for (int j = 0; j < m; j++) { if (en[j].Length > 3) { int c; exactEc.TryGetValue(en[j], out c); exactEc[en[j]] = c + 1; exactE[en[j]] = j; } var k = key(en[j], enS[j]); if (k == null) continue; int c2; cntE.TryGetValue(k, out c2); cntE[k] = c2 + 1; posE[k] = j; }
    var exactTc = new Dictionary<string, int>();
    for (int i = 0; i < n; i++) { if (tr[i].Length > 3) { int c; exactTc.TryGetValue(tr[i], out c); exactTc[tr[i]] = c + 1; } var k = key(tr[i], stS[i]); if (k == null) continue; int c2; cntT.TryGetValue(k, out c2); cntT[k] = c2 + 1; posT[k] = i; }
    var anchors = new List<int[]>();
    for (int i = 0; i < n; i++) {
      int j = -1, c;
      if (tr[i].Length > 3 && exactTc[tr[i]] == 1 && exactEc.TryGetValue(tr[i], out c) && c == 1) j = exactE[tr[i]];
      else { var k = key(tr[i], stS[i]); if (k != null && cntT[k] == 1 && cntE.TryGetValue(k, out c) && c == 1) j = posE[k]; }
      if (j >= 0) anchors.Add(new[] { i, j });
    }
    // en uzun artan alt dizi (j'ye gore)
    var tails = new List<int>(); var prev = new int[anchors.Count];
    for (int a = 0; a < anchors.Count; a++) {
      int j = anchors[a][1]; int lo = 0, hi = tails.Count;
      while (lo < hi) { int mid = (lo + hi) / 2; if (anchors[tails[mid]][1] < j) lo = mid + 1; else hi = mid; }
      prev[a] = lo > 0 ? tails[lo - 1] : -1;
      if (lo == tails.Count) tails.Add(a); else tails[lo] = a;
    }
    var chain = new List<int[]>(); for (int a = tails.Count > 0 ? tails[tails.Count - 1] : -1; a >= 0; a = prev[a]) chain.Add(anchors[a]);
    chain.Reverse();
    var map = new int[n]; for (int i = 0; i < n; i++) map[i] = -1;
    int gapsDp = 0, gapsBig = 0;
    int pi = -1, pj = -1;
    chain.Add(new[] { n, m });
    foreach (var an in chain) {
      int i0 = pi + 1, j0 = pj + 1, li = an[0] - i0, lj = an[1] - j0;
      if (li > 0 && lj > 0) {
        if ((long)li * lj <= 6000000) { Dp(tr, en, stS, enS, i0, li, j0, lj, map); gapsDp++; }
        else gapsBig++;
      }
      if (an[0] < n) map[an[0]] = an[1];
      pi = an[0]; pj = an[1];
    }
    // dusuk puanli eslesmeleri at
    int kept = 0, dropped = 0;
    for (int i = 0; i < n; i++) if (map[i] >= 0) { if (Score(tr[i], en[map[i]], stS[i], enS[map[i]]) < 0.3) { map[i] = -1; dropped++; } else kept++; }
    info = "anchors=" + anchors.Count + " chain=" + (chain.Count - 1) + " dpGaps=" + gapsDp + " bigGaps=" + gapsBig + " kept=" + kept + " dropped=" + dropped;
    return map;
  }

  static void Dp(string[] tr, string[] en, string[] ts, string[] es, int i0, int li, int j0, int lj, int[] map) {
    const double G = -0.2;
    var H = new double[li + 1, lj + 1]; var P = new byte[li + 1, lj + 1];
    for (int a = 1; a <= li; a++) { H[a, 0] = a * G; P[a, 0] = 1; }
    for (int b = 1; b <= lj; b++) { H[0, b] = b * G; P[0, b] = 2; }
    for (int a = 1; a <= li; a++) for (int b = 1; b <= lj; b++) {
      double d = H[a - 1, b - 1] + Score(tr[i0 + a - 1], en[j0 + b - 1], ts[i0 + a - 1], es[j0 + b - 1]);
      double u = H[a - 1, b] + G, l = H[a, b - 1] + G;
      if (d >= u && d >= l) { H[a, b] = d; P[a, b] = 0; } else if (u >= l) { H[a, b] = u; P[a, b] = 1; } else { H[a, b] = l; P[a, b] = 2; }
    }
    int x = li, y = lj;
    while (x > 0 && y > 0) { if (P[x, y] == 0) { map[i0 + x - 1] = j0 + y - 1; x--; y--; } else if (P[x, y] == 1) x--; else y--; }
  }
}
