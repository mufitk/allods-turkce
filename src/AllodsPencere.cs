// Allods launcher penceresi. Kendi is parcaciginda (STA) calisir: metin paketi hazirlanirken PowerShell tarafi ne kadar
// mesgul olursa olsun pencere takilmaz. PowerShell yalnizca Durum/Ilerleme/Kilitle/Kapat/Hata cagirir ve Secim'i okur.
// Cizim tamamen burada (GDI+). Surekli hareket yoktur: afisler 10 saniyede bir yumusakca degisir, gerisi fare ile.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Text;
using System.IO;
using System.Runtime.InteropServices;
using System.Threading;
using System.Windows.Forms;

public class AllodsPencere
{
    AllodsForm form;
    readonly ManualResetEvent hazir = new ManualResetEvent(false);
    volatile string secim = "";
    public string Secim { get { return secim; } }
    // pencerede o an secili dil (tr / en); durum yazilari buna gore cevrilir
    public string Dil { get { var f = form; return f == null ? "tr" : f.SeciliDil; } }
    public bool IsDisposed { get { return form == null || form.IsDisposed || form.Kapandi; } }

    // dil: "tr" ya da "en"; afisler: resim dosyalari ya da base64 metin dosyalari; addonKlasor bos olabilir
    public static AllodsPencere Ac(string dil, string surum, string[] afisler, string addonKlasor)
    {
        var p = new AllodsPencere();
        var t = new Thread(() => {
            try {
                Application.EnableVisualStyles();
                p.form = new AllodsForm(p, dil == "en" ? "en" : "tr", surum, afisler, addonKlasor);
                p.form.Shown += (s, e) => p.hazir.Set();
                Application.Run(p.form);
            } catch (Exception ex) { p.Hata0 = ex.Message; p.hazir.Set(); }
        });
        t.SetApartmentState(ApartmentState.STA); t.IsBackground = true; t.Start();
        p.hazir.WaitOne(15000);
        if (p.Hata0 != null) throw new Exception(p.Hata0);
        return p;
    }
    public string Hata0;
    internal void Sec(string s) { secim = s; }

    void Calistir(Action a) { var f = form; if (f == null || f.IsDisposed || f.Kapandi) return; try { f.BeginInvoke(a); } catch { } }
    public void Durum(string metin, double ilerleme) { Calistir(() => form.DurumAyarla(metin, ilerleme)); }
    public void Kilitle() { Calistir(() => form.Kilitle()); }
    public void AddonKlasoru(string yol) { Calistir(() => form.AddonYol = yol); }
    public void Close() { Calistir(() => form.Close()); }
    // hata kutusu pencerenin is parcaciginda acilir; kapatilana kadar bekler
    public void Hata(string metin, string baslik)
    {
        var f = form;
        if (f == null || f.IsDisposed || f.Kapandi) { MessageBox.Show(metin, baslik, MessageBoxButtons.OK, MessageBoxIcon.Error); return; }
        try { f.Invoke((Action)(() => MessageBox.Show(f, metin, baslik, MessageBoxButtons.OK, MessageBoxIcon.Error))); } catch { }
    }
}

class AllodsForm : Form
{
    [DllImport("dwmapi.dll")] static extern int DwmSetWindowAttribute(IntPtr h, int a, ref int v, int s);
    [DllImport("user32.dll")] static extern bool ReleaseCapture();
    [DllImport("user32.dll")] static extern IntPtr SendMessage(IntPtr h, int m, int w, int l);

    const int G = 960, Y = 560, ALT = 92;      // pencere ve alt serit
    readonly AllodsPencere sahip; string dil; readonly string surum;
    readonly List<Bitmap> afis = new List<Bitmap>(); int afisSira; float gecis = 1f; DateTime gecisBas;
    readonly System.Windows.Forms.Timer zaman = new System.Windows.Forms.Timer();
    string durum = ""; double ilerleme; bool kilit; public bool Kapandi;
    public string AddonYol;
    string ustte = "";                          // fare hangi dugmenin ustunde
    readonly Dictionary<string, Rectangle> alan = new Dictionary<string, Rectangle>();
    Font fBaslik, fDugme, fOyna, fYazi, fKucuk;
    static readonly Color Altin = Color.FromArgb(232, 196, 120), AltinKoyu = Color.FromArgb(176, 128, 52), Yazi = Color.FromArgb(236, 230, 218), Soluk = Color.FromArgb(150, 146, 138);

    static readonly Dictionary<string, string[]> M = new Dictionary<string, string[]> {
        // 0 oyna, 1 addon, 2 hazir, 3 kucult, 4 kapat, 5 surum, 6 bekle
        { "tr", new[] { "OYNA", "Addon klasörü", "Hazır", "Küçült", "Kapat", "Sürüm", "Hazırlanıyor…" } },
        { "en", new[] { "PLAY", "Addons folder", "Ready", "Minimize", "Close", "Version", "Preparing…" } },
    };

    public AllodsForm(AllodsPencere sahip, string dil, string surum, string[] afisler, string addonKlasor)
    {
        this.sahip = sahip; this.dil = dil; this.surum = surum; AddonYol = addonKlasor;
        Text = "Allods"; FormBorderStyle = FormBorderStyle.None; StartPosition = FormStartPosition.CenterScreen;
        ClientSize = new Size(G, Y); BackColor = Color.FromArgb(12, 12, 14); KeyPreview = true;
        SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.UserPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true);
        fBaslik = YaziTipi(new[] { "Palatino Linotype", "Book Antiqua", "Georgia" }, 30, FontStyle.Bold);
        fOyna = YaziTipi(new[] { "Palatino Linotype", "Book Antiqua", "Georgia" }, 19, FontStyle.Bold);
        fDugme = YaziTipi(new[] { "Segoe UI Semibold", "Segoe UI" }, 10.5f, FontStyle.Regular);
        fYazi = YaziTipi(new[] { "Segoe UI" }, 10f, FontStyle.Regular);
        fKucuk = YaziTipi(new[] { "Segoe UI" }, 8.5f, FontStyle.Regular);
        durum = M[dil][2];
        foreach (var a in afisler ?? new string[0]) { try { afis.Add(AfisYukle(a)); } catch { } }
        gecisBas = DateTime.Now;
        zaman.Interval = 40; zaman.Tick += (s, e) => Tik(); zaman.Start();
        FormClosed += (s, e) => { Kapandi = true; zaman.Stop(); if (sahip.Secim == "") sahip.Sec("iptal"); };
        KeyDown += (s, e) => { if (e.KeyCode == Keys.Enter) Oyna(); else if (e.KeyCode == Keys.Escape) Close(); };
        try { Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath); } catch { }
    }

    static Font YaziTipi(string[] adlar, float boy, FontStyle stil)
    {
        using (var k = new InstalledFontCollection())
            foreach (var ad in adlar) foreach (var f in k.Families) if (string.Equals(f.Name, ad, StringComparison.OrdinalIgnoreCase)) return new Font(ad, boy, stil);
        return new Font(FontFamily.GenericSansSerif, boy, stil);
    }

    // afis bir kez pencere boyutuna kesilir; her karede yeniden olceklenmez
    Bitmap AfisYukle(string yol)
    {
        byte[] b = yol.EndsWith(".txt", StringComparison.OrdinalIgnoreCase) ? Convert.FromBase64String(File.ReadAllText(yol).Trim()) : File.ReadAllBytes(yol);
        using (var ms = new MemoryStream(b)) using (var k = Image.FromStream(ms)) {
            if (k.Width < 800) throw new Exception("afis bu pencere icin kucuk");   // eski serit afisler bulanik olur
            float oran = Math.Max((float)G / k.Width, (float)Y / k.Height); float kw = G / oran, kh = Y / oran;
            float kx = (k.Width - kw) / 2, ky = Math.Max(0, Math.Min(k.Height - kh, k.Height * 0.4f - kh / 2));
            var s = new Bitmap(G, Y);
            using (var g = Graphics.FromImage(s)) {
                g.InterpolationMode = InterpolationMode.HighQualityBicubic; g.PixelOffsetMode = PixelOffsetMode.HighQuality;
                g.DrawImage(k, new Rectangle(0, 0, G, Y), kx, ky, kw, kh, GraphicsUnit.Pixel);
                // okunurluk: solda ve altta koyulasma, ustte hafif
                using (var lb = new LinearGradientBrush(new Rectangle(0, 0, G, Y), Color.FromArgb(200, 8, 8, 10), Color.FromArgb(0, 8, 8, 10), 0f)) {
                    var cb = new ColorBlend(3); cb.Colors = new[] { Color.FromArgb(190, 8, 8, 10), Color.FromArgb(60, 8, 8, 10), Color.FromArgb(0, 8, 8, 10) }; cb.Positions = new[] { 0f, 0.45f, 1f };
                    lb.InterpolationColors = cb; g.FillRectangle(lb, 0, 0, G, Y);
                }
                using (var ub = new LinearGradientBrush(new Rectangle(0, 0, G, 120), Color.FromArgb(150, 8, 8, 10), Color.FromArgb(0, 8, 8, 10), 90f)) g.FillRectangle(ub, 0, 0, G, 120);
                using (var ab = new LinearGradientBrush(new Rectangle(0, Y - 260, G, 260), Color.FromArgb(0, 10, 10, 12), Color.FromArgb(235, 10, 10, 12), 90f)) g.FillRectangle(ab, 0, Y - 260, G, 260);
            }
            return s;
        }
    }

    protected override CreateParams CreateParams { get { var c = base.CreateParams; c.ClassStyle |= 0x20000; /* golge */ return c; } }
    protected override void OnHandleCreated(EventArgs e)
    {
        base.OnHandleCreated(e);
        // Windows 11: yuvarlak, yumusak kenarli pencere koseleri (Windows 10'da etkisiz)
        try { int v = 2; DwmSetWindowAttribute(Handle, 33, ref v, 4); } catch { }
    }

    void Tik()
    {
        if (afis.Count > 1) {
            double t = (DateTime.Now - gecisBas).TotalSeconds;
            if (gecis >= 1f && t > 10) { afisSira = (afisSira + 1) % afis.Count; gecis = 0f; gecisBas = DateTime.Now; }
            else if (gecis < 1f) { gecis = (float)Math.Min(1.0, t / 1.2); Invalidate(new Rectangle(0, 0, G, Y - ALT)); }
        }
    }

    public void DurumAyarla(string m, double i) { durum = m ?? ""; if (i >= 0) ilerleme = Math.Max(0, Math.Min(1, i)); Invalidate(new Rectangle(0, Y - ALT, G, ALT)); }
    public string SeciliDil { get { return dil; } }
    public void Kilitle() { kilit = true; durum = M[dil][6]; Invalidate(); }

    void Oyna() { if (kilit) return; sahip.Sec(dil); Kilitle(); }

    // ---- cizim ----
    protected override void OnPaint(PaintEventArgs e)
    {
        var g = e.Graphics; g.SmoothingMode = SmoothingMode.AntiAlias; g.TextRenderingHint = TextRenderingHint.ClearTypeGridFit; g.PixelOffsetMode = PixelOffsetMode.HighQuality;
        alan.Clear();
        // afis
        if (afis.Count > 0) {
            int onceki = (afisSira - 1 + afis.Count) % afis.Count;
            if (gecis < 1f) { g.DrawImageUnscaled(afis[onceki], 0, 0); Saydam(g, afis[afisSira], gecis); }
            else g.DrawImageUnscaled(afis[afisSira], 0, 0);
        } else using (var b = new LinearGradientBrush(ClientRectangle, Color.FromArgb(34, 30, 26), Color.FromArgb(10, 10, 12), 90f)) g.FillRectangle(b, ClientRectangle);

        // baslik: ALLODS, harf araligi genis, altin
        IzliYaz(g, "ALLODS", fBaslik, 40, 34, 7f);
        using (var p = new Pen(Color.FromArgb(150, Altin), 1f)) g.DrawLine(p, 42, 84, 150, 84);

        // sag ust: kucult ve kapat
        Dugme(g, "kucult", new Rectangle(G - 92, 0, 46, 34));
        Dugme(g, "kapat", new Rectangle(G - 46, 0, 46, 34));

        // alt serit
        int y0 = Y - ALT;
        using (var b = new SolidBrush(Color.FromArgb(150, 8, 8, 10))) g.FillRectangle(b, 0, y0, G, ALT);
        using (var p = new Pen(Color.FromArgb(40, 255, 255, 255))) g.DrawLine(p, 0, y0, G, y0);

        // dil secici: tek parca, iki bolum
        var dr = new Rectangle(36, y0 + 28, 210, 36);
        using (var yol = Yuvarlak(dr, 18)) { using (var b = new SolidBrush(Color.FromArgb(120, 0, 0, 0))) g.FillPath(b, yol); using (var p = new Pen(Color.FromArgb(60, 255, 255, 255))) g.DrawPath(p, yol); }
        DilBolum(g, "tr", "Türkçe", new Rectangle(dr.X + 3, dr.Y + 3, 102, 30));
        DilBolum(g, "en", "English", new Rectangle(dr.X + 105, dr.Y + 3, 102, 30));

        // addon klasoru baglantisi
        var ar = new Rectangle(272, y0 + 28, 150, 36); alan["addon"] = ar;
        bool au = ustte == "addon" && !string.IsNullOrEmpty(AddonYol);
        Color ac = string.IsNullOrEmpty(AddonYol) ? Color.FromArgb(90, Soluk) : (au ? Altin : Soluk);
        using (var b = new SolidBrush(ac)) {
            // klasor simgesi
            using (var p = new Pen(ac, 1.4f)) { int fx = ar.X + 3, fy = ar.Y + 12; g.DrawLines(p, new[] { new Point(fx, fy + 12), new Point(fx, fy), new Point(fx + 6, fy), new Point(fx + 8, fy + 2), new Point(fx + 16, fy + 2), new Point(fx + 16, fy + 12), new Point(fx, fy + 12) }); }
            g.DrawString(M[dil][1], fDugme, b, ar.X + 24, ar.Y + 8);
        }

        // durum ve ilerleme
        int px = 450, pw = G - 260 - px;
        using (var b = new SolidBrush(Yazi)) { var sf = new StringFormat { Trimming = StringTrimming.EllipsisWord, LineAlignment = StringAlignment.Far }; g.DrawString(durum, fYazi, b, new RectangleF(px, y0 + 8, pw, 40), sf); }
        using (var b = new SolidBrush(Color.FromArgb(50, 255, 255, 255))) g.FillRectangle(b, px, y0 + 52, pw, 4);
        if (ilerleme > 0) {
            int w = (int)(pw * ilerleme);
            using (var b = new LinearGradientBrush(new Rectangle(px, 0, Math.Max(1, w), 1), AltinKoyu, Altin, 0f)) g.FillRectangle(b, px, y0 + 52, w, 4);
        }
        using (var b = new SolidBrush(Soluk)) g.DrawString(M[dil][5] + " " + surum, fKucuk, b, px, y0 + 62);

        // OYNA
        var or = new Rectangle(G - 236, y0 + 20, 200, 52); alan["oyna"] = or;
        bool ou = ustte == "oyna" && !kilit;
        using (var yol = Yuvarlak(or, 8)) {
            Color c1 = kilit ? Color.FromArgb(120, 110, 96) : (ou ? Color.FromArgb(255, 226, 150) : Color.FromArgb(238, 200, 120));
            Color c2 = kilit ? Color.FromArgb(80, 72, 62) : (ou ? Color.FromArgb(214, 160, 70) : Color.FromArgb(190, 136, 56));
            using (var b = new LinearGradientBrush(or, c1, c2, 90f)) g.FillPath(b, yol);
            using (var p = new Pen(Color.FromArgb(kilit ? 40 : 110, 255, 255, 255))) g.DrawPath(p, yol);
        }
        var so = new StringFormat { Alignment = StringAlignment.Center, LineAlignment = StringAlignment.Center };
        using (var b = new SolidBrush(kilit ? Color.FromArgb(200, 40, 34, 26) : Color.FromArgb(36, 22, 6))) g.DrawString(M[dil][0], fOyna, b, or, so);
    }

    void IzliYaz(Graphics g, string s, Font f, float x, float y, float aralik)
    {
        float cx = x;
        using (var gol = new SolidBrush(Color.FromArgb(120, 0, 0, 0)))
        using (var b = new LinearGradientBrush(new RectangleF(0, y, 10, f.Height), Color.FromArgb(255, 238, 196), AltinKoyu, 90f))
            foreach (char c in s) {
                string h = c.ToString();
                g.DrawString(h, f, gol, cx + 1, y + 2); g.DrawString(h, f, b, cx, y);
                cx += g.MeasureString(h, f, PointF.Empty, StringFormat.GenericTypographic).Width + aralik;
            }
    }

    void DilBolum(Graphics g, string kod, string ad, Rectangle r)
    {
        alan["dil_" + kod] = r; bool sec = dil == kod, u = ustte == "dil_" + kod && !kilit;
        if (sec) using (var yol = Yuvarlak(r, 15)) using (var b = new SolidBrush(Color.FromArgb(235, 232, 196, 120))) g.FillPath(b, yol);
        else if (u) using (var yol = Yuvarlak(r, 15)) using (var b = new SolidBrush(Color.FromArgb(40, 255, 255, 255))) g.FillPath(b, yol);
        var so = new StringFormat { Alignment = StringAlignment.Center, LineAlignment = StringAlignment.Center };
        using (var b = new SolidBrush(sec ? Color.FromArgb(30, 20, 8) : Yazi)) g.DrawString(ad, fDugme, b, r, so);
    }

    void Dugme(Graphics g, string ad, Rectangle r)
    {
        alan[ad] = r;
        if (ustte == ad) using (var b = new SolidBrush(ad == "kapat" ? Color.FromArgb(200, 196, 43, 28) : Color.FromArgb(40, 255, 255, 255))) g.FillRectangle(b, r);
        using (var p = new Pen(Color.FromArgb(220, 236, 230, 218), 1.2f)) {
            int cx = r.X + r.Width / 2, cy = r.Y + r.Height / 2;
            if (ad == "kapat") { g.DrawLine(p, cx - 5, cy - 5, cx + 5, cy + 5); g.DrawLine(p, cx + 5, cy - 5, cx - 5, cy + 5); }
            else g.DrawLine(p, cx - 5, cy, cx + 5, cy);
        }
    }

    static void Saydam(Graphics g, Image im, float a)
    {
        var cm = new System.Drawing.Imaging.ColorMatrix(); cm.Matrix33 = a;
        using (var ia = new System.Drawing.Imaging.ImageAttributes()) { ia.SetColorMatrix(cm); g.DrawImage(im, new Rectangle(0, 0, im.Width, im.Height), 0, 0, im.Width, im.Height, GraphicsUnit.Pixel, ia); }
    }

    static string Kisalt(Graphics g, string s, Font f, int w)
    {
        if (g.MeasureString(s, f).Width <= w) return s;
        while (s.Length > 1 && g.MeasureString(s + "…", f).Width > w) s = s.Substring(0, s.Length - 1);
        return s + "…";
    }

    static GraphicsPath Yuvarlak(Rectangle r, int y)
    {
        var p = new GraphicsPath(); int d = y * 2;
        p.AddArc(r.X, r.Y, d, d, 180, 90); p.AddArc(r.Right - d, r.Y, d, d, 270, 90);
        p.AddArc(r.Right - d, r.Bottom - d, d, d, 0, 90); p.AddArc(r.X, r.Bottom - d, d, d, 90, 90); p.CloseFigure(); return p;
    }

    // ---- fare ----
    string Bul(Point p) { foreach (var k in alan) if (k.Value.Contains(p)) return k.Key; return ""; }
    protected override void OnMouseMove(MouseEventArgs e)
    {
        string b = Bul(e.Location);
        if (b != ustte) { ustte = b; Cursor = b == "" || (b == "addon" && string.IsNullOrEmpty(AddonYol)) ? Cursors.Default : Cursors.Hand; Invalidate(); }
    }
    protected override void OnMouseLeave(EventArgs e) { if (ustte != "") { ustte = ""; Invalidate(); } }
    protected override void OnMouseDown(MouseEventArgs e)
    {
        if (e.Button != MouseButtons.Left) return;
        string b = Bul(e.Location);
        if (b == "") { ReleaseCapture(); SendMessage(Handle, 0xA1, 2, 0); return; }   // bos yerden surukle
        if (b == "kapat") Close();
        else if (b == "kucult") WindowState = FormWindowState.Minimized;
        else if (b == "oyna") Oyna();
        else if (b.StartsWith("dil_") && !kilit) { dil = b.Substring(4); if (durum == M["tr"][2] || durum == M["en"][2]) durum = M[dil][2]; Invalidate(); }
        else if (b == "addon" && !string.IsNullOrEmpty(AddonYol)) {
            try { Directory.CreateDirectory(AddonYol); Process.Start("explorer.exe", "\"" + AddonYol + "\""); } catch { }
        }
    }
}
