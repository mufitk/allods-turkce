# Allods Trium ana penceresi: ucan adalarla dil secimi, addon ve durum panelleri, yuvarlak "Oyunu baslat" dugmesi. Windows Forms; ek bir sey kurmak gerekmez.
# Pencere yalnizca secim ve bilgi icindir: asil isi Baslat.ps1 yapar, uzun beklemelerde pencereyi Adim ile canli tutar.
# Dil dugmesi yalnizca pencere dilini ve secimi degistirir; oyun "Oyunu baslat" dugmesine basilinca acilir.
Add-Type -AssemblyName System.Windows.Forms, System.Drawing, Microsoft.VisualBasic
[System.Windows.Forms.Application]::EnableVisualStyles()

# Allods Trium temasi: afisle uyumlu koyu orman yesili, zumrut ve altin; turkuaz vurgu
$global:ATRenk = @{
    Zemin = [System.Drawing.Color]::FromArgb(16, 13, 9);   Panel = [System.Drawing.Color]::FromArgb(26, 21, 14)
    Altin = [System.Drawing.Color]::FromArgb(236, 196, 110); Yazi = [System.Drawing.Color]::FromArgb(243, 230, 200)
    Soluk = [System.Drawing.Color]::FromArgb(176, 160, 130); Secili = [System.Drawing.Color]::FromArgb(240, 210, 140)
    Koyu = [System.Drawing.Color]::FromArgb(28, 18, 6); Cizgi = [System.Drawing.Color]::FromArgb(110, 84, 40)
    Baslik = [System.Drawing.Color]::FromArgb(60, 44, 20); Yesil = [System.Drawing.Color]::FromArgb(120, 220, 150)
    Mavi = [System.Drawing.Color]::FromArgb(214, 168, 84); Turkuaz = [System.Drawing.Color]::FromArgb(240, 200, 120)
}
$global:ATYazitipi = 'Palatino Linotype'

# Pencere dili: arayuz metinleri (Windows'ta bu yazi tipleri Turkce ve Kiril harflerini gosterir)
$global:ATMetin = @{
    tr = @{ Baslik = 'Oyunu hangi dilde açmak istiyorsun?'; Baslat = 'Oyunu başlat'; Addon = 'Addonları kur...'; Harf = 'Türkçe harfleri olduğu gibi göster (ğ ş İ)'
            Aciklama = 'Metnin yaklaşık %90''ı Türkçe, kalanı İngilizce.'; Kayit = 'Ayrıntılar'
            AdPencere = 'Addonları kur'; AdBilgi = "Her dil için bir klasör göster (örnek: addons-en, addons-tr) ve addonlarını oraya koy.`r`nOyun o dilde açılırken işaretli addonlar kurulur, diğer dillerinkiler kaldırılır."
            Gozat = 'Klasör seç...'; Kaydet = 'Kaydet'; Vazgec = 'Vazgeç'; KlasorYok = 'Klasör yok. Seç ya da oluştur, sonra addonlarını koy.'; Bulundu = 'addon bulundu.'; KlasorBasligi = 'addonlarının klasörü' }
    en = @{ Baslik = 'Which language do you want to play in?'; Baslat = 'Start game'; Addon = 'Install addons...'; Harf = 'Show Turkish letters as they are (ğ ş İ)'
            Aciklama = 'Full English texts (HerasX / Allods-English).'; Kayit = 'Details'
            AdPencere = 'Install addons'; AdBilgi = "Pick a folder for each language (for example addons-en, addons-tr) and put your addons there.`r`nWhen the game starts in that language the checked addons are installed and the other languages' addons are removed."
            Gozat = 'Choose folder...'; Kaydet = 'Save'; Vazgec = 'Cancel'; KlasorYok = 'No such folder. Choose or create it, then put your addons in.'; Bulundu = 'addons found.'; KlasorBasligi = 'addons folder' }
    ru = @{ Baslik = 'На каком языке запустить игру?'; Baslat = 'Запустить игру'; Addon = 'Установить аддоны...'; Harf = 'Показывать турецкие буквы как есть (ğ ş İ)'
            Aciklama = 'Оригинальный клиент, без изменений.'; Kayit = 'Подробности'
            AdPencere = 'Установка аддонов'; AdBilgi = "Укажите папку для каждого языка (например addons-en, addons-tr) и положите туда аддоны.`r`nПри запуске игры на этом языке отмеченные аддоны ставятся, аддоны других языков убираются."
            Gozat = 'Выбрать папку...'; Kaydet = 'Сохранить'; Vazgec = 'Отмена'; KlasorYok = 'Папки нет. Выберите или создайте её, затем положите аддоны.'; Bulundu = 'аддонов найдено.'; KlasorBasligi = 'папка аддонов' }
}
# Yeni pencerenin metinleri (eski $global:ATMetin'e eklenir)
$global:ATMetin2 = @{
    tr = @{ Hosgeldin = "Allods Trium'a hoş geldin"; SeciliDil = 'Seçili dil'; AddonBaslik = 'Addonlar'; Durum = 'DURUM'
            DAdon = 'Addon'; DKlasor = 'Klasör'; DAyar = 'Ayar'; DGunluk = 'Günlük'; Alt = 'Allods Trium · topluluk yaması, resmî değildir'
            S1 = 'Allods Trium sürümü'; S1G = 'Allods Trium güncel'; S2 = 'Oyunu açacak program'; S3 = 'Resmî Türkçe metin'; S4 = 'Addonlar'; S4K = 'Addonlar kuruldu'
            S5 = 'Hazır, "Oyunu başlat"a bas'; S5B = 'Oyun başlatılıyor'; Surum = 'sürüm'; TrSurum = 'Türk sürümü'; Hazir = 'Hazır.'; Bekle = 'Hazırlanıyor...'
            AddonYok = 'klasör boş'; AyarBaslik = 'Ayarlar'; Tamam = 'Tamam' }
    en = @{ Hosgeldin = 'Welcome to Allods Trium'; SeciliDil = 'Language'; AddonBaslik = 'Addons'; Durum = 'STATUS'
            DAdon = 'Addons'; DKlasor = 'Folder'; DAyar = 'Settings'; DGunluk = 'Log'; Alt = 'Allods Trium · community patch, not official'
            S1 = 'Allods Trium version'; S1G = 'Allods Trium up to date'; S2 = 'Game launcher'; S3 = 'Official Turkish text'; S4 = 'Addons'; S4K = 'Addons installed'
            S5 = 'Ready, press "Start game"'; S5B = 'Starting the game'; Surum = 'version'; TrSurum = 'Turkish build'; Hazir = 'Ready.'; Bekle = 'Preparing...'
            AddonYok = 'folder empty'; AyarBaslik = 'Settings'; Tamam = 'OK' }
    ru = @{ Hosgeldin = 'Добро пожаловать в Allods Trium'; SeciliDil = 'Язык'; AddonBaslik = 'Аддоны'; Durum = 'СОСТОЯНИЕ'
            DAdon = 'Аддоны'; DKlasor = 'Папка'; DAyar = 'Настройки'; DGunluk = 'Журнал'; Alt = 'Allods Trium · патч сообщества, неофициальный'
            S1 = 'Версия Allods Trium'; S1G = 'Allods Trium обновлён'; S2 = 'Программа запуска'; S3 = 'Официальный турецкий текст'; S4 = 'Аддоны'; S4K = 'Аддоны установлены'
            S5 = 'Готово, нажмите «Запустить игру»'; S5B = 'Игра запускается'; Surum = 'версия'; TrSurum = 'турецкая сборка'; Hazir = 'Готово.'; Bekle = 'Подготовка...'
            AddonYok = 'папка пуста'; AyarBaslik = 'Настройки'; Tamam = 'OK' }
}
$global:ATKisa = @{ tr = 'Metnin %90''ı Türkçe'; en = 'full English text'; ru = 'оригинальный клиент' }
$global:ATDiller = [ordered]@{ tr = 'Türkçe'; en = 'English'; ru = 'Русский' }
$global:ATDil = 'tr'
$global:ATUI = @{}

function Set-Dugme($d, $secili) {
    $d.FlatStyle = 'Flat'; $d.FlatAppearance.BorderColor = $global:ATRenk.Altin; $d.FlatAppearance.BorderSize = 1
    $d.Cursor = [System.Windows.Forms.Cursors]::Hand
    if ($secili) { $d.BackColor = $global:ATRenk.Secili; $d.ForeColor = $global:ATRenk.Koyu } else { $d.BackColor = $global:ATRenk.Panel; $d.ForeColor = $global:ATRenk.Altin }
}

# Titremesiz cizim (DoubleBuffered korumali bir ozellik)
function Set-CiftTampon($c) { $c.GetType().GetProperty('DoubleBuffered', [Reflection.BindingFlags]'NonPublic,Instance').SetValue($c, $true, $null) }

function New-Yuvarlak($x, $y, $w, $h, $r) {
    $p = New-Object System.Drawing.Drawing2D.GraphicsPath; $d = $r * 2
    $p.AddArc($x, $y, $d, $d, 180, 90); $p.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $p.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90); $p.AddArc($x, $y + $h - $d, $d, $d, 90, 90); $p.CloseFigure(); $p
}
function Get-Yazi($ad, $boy, $stil = 'Regular') { New-Object System.Drawing.Font($ad, [float]$boy, [System.Drawing.FontStyle]$stil) }
# cizim hatasi gunluge bir kez yazilir (her karede tekrar etmesin)
function Write-CizimHata($h) { $k = "$($h.InvocationInfo.ScriptLineNumber)"; if (-not $global:ATHatalar) { $global:ATHatalar = @{} }; if (-not $global:ATHatalar[$k]) { $global:ATHatalar[$k] = 1; Yaz-Gunluk "cizim, satir ${k}: $($h.Exception.Message)" } }
# Doku: boyali tuval gibi ince lekeler ve firca izleri (zemine ve panellere hafifce bindirilir)
function New-Doku {
    $b = New-Object System.Drawing.Bitmap(192, 192); $g = [System.Drawing.Graphics]::FromImage($b); $g.SmoothingMode = 'AntiAlias'
    $rnd = New-Object System.Random(11)
    for ($i = 0; $i -lt 2600; $i++) {
        $a = $rnd.Next(5, 24); $c = if ($rnd.Next(2)) { [System.Drawing.Color]::FromArgb($a, 200, 255, 220) } else { [System.Drawing.Color]::FromArgb($a, 0, 0, 0) }
        $g.FillRectangle((New-Object System.Drawing.SolidBrush($c)), $rnd.Next(0, 192), $rnd.Next(0, 192), $rnd.Next(1, 3), $rnd.Next(1, 3))
    }
    for ($i = 0; $i -lt 46; $i++) {
        $x = $rnd.Next(-20, 192); $y = $rnd.Next(0, 192); $u = $rnd.Next(18, 60)
        $kalem = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb($rnd.Next(6, 16), 180, 240, 200), [float]($rnd.Next(1, 4)))
        $g.DrawBezier($kalem, $x, $y, $x + $u / 3, $y - $rnd.Next(2, 8), $x + 2 * $u / 3, $y + $rnd.Next(2, 8), $x + $u, $y + $rnd.Next(-6, 6))
    }
    $g.Dispose(); New-Object System.Drawing.TextureBrush($b)
}
function Get-Firca($renk) { New-Object System.Drawing.SolidBrush($renk) }

# Durum panelinin satirlari: @(etiket, deger, renk)
function Set-Durum($i, $etiket, $deger) {
    $u = $global:AllodsUI; if (-not $u -or -not $u.Satirlar) { return }
    if ($null -ne $etiket) { $u.Satirlar[$i][0] = $etiket }
    if ($null -ne $deger) { $u.Satirlar[$i][1] = $deger }
    if ($u.DurumKutu) { $u.DurumKutu.Invalidate() }
}

# Secili dilin addonlari (addon_ayar.json + klasor)
function Update-AddonListesi {
    $u = $global:AllodsUI
    $u.Addonlar = @(); $u.AddonKlasor = ''; $u.AddonKayma = 0
    try {
        $ayar = Get-AddonAyar; $a = $ayar[$global:ATDil]; $u.AddonKlasor = $a.Klasor
        $u.Addonlar = @(Get-KlasorAddonlari $a.Klasor | ForEach-Object { @{ Ad = $_.Name; Acik = ($a.Kapali -notcontains $_.Name) } })
    } catch { Yaz-Gunluk "addon listesi: $($_.Exception.Message)" }
    if ($u.Satirlar -and -not $u.Kilit) { $u.Satirlar[3][1] = "$(@($u.Addonlar | Where-Object { $_.Acik }).Count) / $(@($u.Addonlar).Count)" }
    if ($u.AddonKutu) { $u.AddonKutu.Invalidate() }
}

# Pencere dilini degistirir: tum yazilar secilen dile gecer
function Set-PencereDili($kod) {
    $global:ATDil = $kod; $m = $global:ATMetin[$kod]; $n = $global:ATMetin2[$kod]; $u = $global:ATUI
    $u.Harf.Text = $m.Harf
    $u.Satirlar[0][0] = $n.S1G; $u.Satirlar[1][0] = $n.S2; $u.Satirlar[2][0] = $n.S3; $u.Satirlar[3][0] = $n.S4; $u.Satirlar[4][0] = $n.S5
    $u.Satirlar[0][1] = "$($n.Surum) $($u.Surum)"; if ($u.TrSurum) { $u.Satirlar[2][1] = "$($n.TrSurum) $($u.TrSurum)" }
    $u.Durum = $n.Hazir
    Update-AddonListesi
    foreach ($c in $u.Form.Controls) { $c.Invalidate() }
    $u.Form.Invalidate(); $u.Form.Tag = ''
}

function Get-BaslaticiAdi {
    try {
        $ayar = Join-Path $Cikti 'baslatici.txt'
        if (Test-Path -LiteralPath $ayar) { $s = (Read-Metin $ayar).ToLowerInvariant(); if ($s -eq 'astrum') { return 'Astrum Play' } elseif ($s -eq 'vk') { return 'VK Play' } }
        $ad = @(@(foreach ($sema in 'mailrugames', 'vkplay', 'astrumplay') {
            $k = [string](Get-ItemProperty "Registry::HKEY_CLASSES_ROOT\$sema\shell\open\command" -ErrorAction SilentlyContinue).'(default)'
            if ($k -match '^"?([^"]+?\.exe)"?' -and (Test-Path -LiteralPath $Matches[1])) { if ((Split-Path -Leaf $Matches[1]) -like 'Astrum*') { 'Astrum Play' } else { 'VK Play' } }
        }) | Select-Object -Unique)
        if ($ad.Count -eq 1) { return $ad[0] }
    } catch { Write-CizimHata $_ }
    '—'
}

# Pencereyi kurar ve gosterir. Donus: pencere nesnesi. "Oyunu baslat"a basinca $Arayuz.Tag secilen dil (tr / en / ru) olur, kapatilirsa 'iptal'.
# Kose logosu: veri\gorsel_logo.txt'deki katmanlar (usturlap halkalari + ALLODS yazisi). Pencerenin sol ust kosesinden disari tasar,
# arka plani yoktur (katmanli pencere, piksel bazinda saydamlik); halkalar kendi hizlarinda doner.
if (-not ('ATLogoPencere' -as [type])) {
    # derlenemezse pencere eski yazili logoyla acilir
    try { Add-Type -ReferencedAssemblies System.Windows.Forms, System.Drawing -TypeDefinition @'
using System; using System.Diagnostics; using System.Drawing; using System.Drawing.Drawing2D; using System.Drawing.Imaging; using System.IO;
using System.Runtime.InteropServices; using System.Windows.Forms;
public class ATLogoPencere : Form {
    [StructLayout(LayoutKind.Sequential)] struct PT { public int x, y; public PT(int a, int b) { x = a; y = b; } }
    [StructLayout(LayoutKind.Sequential)] struct SZ { public int cx, cy; public SZ(int a, int b) { cx = a; cy = b; } }
    [StructLayout(LayoutKind.Sequential, Pack = 1)] struct BF { public byte Op, Flags, Alpha, Format; }
    [DllImport("user32.dll")] static extern bool UpdateLayeredWindow(IntPtr h, IntPtr dst, ref PT pos, ref SZ size, IntPtr src, ref PT srcPos, int key, ref BF bf, int flags);
    [DllImport("user32.dll")] static extern IntPtr GetDC(IntPtr h);
    [DllImport("user32.dll")] static extern int ReleaseDC(IntPtr h, IntPtr dc);
    [DllImport("gdi32.dll")] static extern IntPtr CreateCompatibleDC(IntPtr dc);
    [DllImport("gdi32.dll")] static extern bool DeleteDC(IntPtr dc);
    [DllImport("gdi32.dll")] static extern IntPtr SelectObject(IntPtr dc, IntPtr o);
    [DllImport("gdi32.dll")] static extern bool DeleteObject(IntPtr o);
    Bitmap[] resim; float[] hiz, mx, my; Bitmap tuval; Timer zaman; Stopwatch saat = Stopwatch.StartNew(); Form sahip; Point kayma;
    // satir: hiz;merkezX;merkezY;base64 PNG  ("#" ile baslayan satirlar aciklama)
    public ATLogoPencere(Form sahip, string[] satirlar, int kx, int ky, int en, int boy) {
        this.sahip = sahip; kayma = new Point(kx, ky);
        FormBorderStyle = FormBorderStyle.None; ShowInTaskbar = false; StartPosition = FormStartPosition.Manual;
        var r = new System.Collections.Generic.List<Bitmap>(); var h = new System.Collections.Generic.List<float>();
        var x = new System.Collections.Generic.List<float>(); var y = new System.Collections.Generic.List<float>();
        var ic = System.Globalization.CultureInfo.InvariantCulture;
        foreach (string s in satirlar) {
            if (string.IsNullOrWhiteSpace(s) || s.StartsWith("#")) continue;
            string[] p = s.Trim().Split(';'); if (p.Length != 4) continue;
            using (var ms = new MemoryStream(Convert.FromBase64String(p[3]))) using (var b = new Bitmap(ms)) r.Add(new Bitmap(b));
            h.Add(float.Parse(p[0], ic)); x.Add(float.Parse(p[1], ic)); y.Add(float.Parse(p[2], ic));
        }
        if (r.Count == 0) throw new Exception("logo katmani yok");
        resim = r.ToArray(); hiz = h.ToArray(); mx = x.ToArray(); my = y.ToArray();
        tuval = new Bitmap(en, boy, PixelFormat.Format32bppArgb); Size = new Size(en, boy);
        sahip.Move += delegate { Yerlestir(); };
        sahip.Resize += delegate { Visible = sahip.WindowState != FormWindowState.Minimized; Yerlestir(); };
        sahip.FormClosed += delegate { zaman.Stop(); Close(); };
        zaman = new Timer(); zaman.Interval = 33; zaman.Tick += delegate { Ciz(); };
    }
    protected override CreateParams CreateParams { get { CreateParams c = base.CreateParams; c.ExStyle |= 0x80000 | 0x20 | 0x80 | 0x08000000; return c; } }
    protected override bool ShowWithoutActivation { get { return true; } }
    public void Baslat() { Yerlestir(); Show(sahip); Ciz(); zaman.Start(); }
    void Yerlestir() { Location = new Point(sahip.Left + kayma.X, sahip.Top + kayma.Y); if (IsHandleCreated) Ciz(); }
    void Ciz() {
        if (!IsHandleCreated || !Visible) return;
        float t = (float)saat.Elapsed.TotalSeconds;
        using (Graphics g = Graphics.FromImage(tuval)) {
            g.Clear(Color.Transparent); g.SmoothingMode = SmoothingMode.AntiAlias;
            g.InterpolationMode = InterpolationMode.HighQualityBicubic; g.PixelOffsetMode = PixelOffsetMode.HighQuality; g.CompositingQuality = CompositingQuality.HighQuality;
            for (int i = 0; i < resim.Length; i++) {
                g.ResetTransform(); g.TranslateTransform(mx[i], my[i]);
                if (hiz[i] != 0) g.RotateTransform((hiz[i] * t) % 360f);
                g.DrawImage(resim[i], -resim[i].Width / 2f, -resim[i].Height / 2f, resim[i].Width, resim[i].Height);
            }
        }
        IntPtr ekran = GetDC(IntPtr.Zero), dc = CreateCompatibleDC(ekran), hb = IntPtr.Zero, eski = IntPtr.Zero;
        try {
            hb = tuval.GetHbitmap(Color.FromArgb(0)); eski = SelectObject(dc, hb);
            PT konum = new PT(Left, Top), sifir = new PT(0, 0); SZ boy = new SZ(tuval.Width, tuval.Height);
            BF bf = new BF(); bf.Op = 0; bf.Flags = 0; bf.Alpha = 255; bf.Format = 1;
            UpdateLayeredWindow(Handle, ekran, ref konum, ref boy, dc, ref sifir, 0, ref bf, 2);
        } finally { ReleaseDC(IntPtr.Zero, ekran); if (hb != IntPtr.Zero) { SelectObject(dc, eski); DeleteObject(hb); } DeleteDC(dc); }
    }
}
'@
    } catch { Yaz-Gunluk "logo derlenemedi: $($_.Exception.Message)" }
}

function Show-Arayuz($surum, $onceki) {
    $r = $global:ATRenk
    $f = New-Object System.Windows.Forms.Form
    $f.Text = "Allods Trium $surum"; $f.StartPosition = 'CenterScreen'; $f.FormBorderStyle = 'None'; $f.MaximizeBox = $false
    $f.AutoScaleMode = 'None'; $f.ClientSize = New-Object System.Drawing.Size(760, 600); $f.Font = Get-Yazi 'Constantia' 10
    $f.BackColor = $r.Zemin; $f.ForeColor = $r.Yazi; $f.Tag = ''; Set-CiftTampon $f
    # global kopya: Paket-Uret.ps1 gibi & ile cagrilan betiklerde $script: baska kapsami gosterir
    $u = $global:ATUI = $global:AllodsUI = @{ Form = $f; Diller = @{}; Surum = $surum; Zaman0 = [DateTime]::Now; Ilerleme = 0.0; Kilit = $false; Durum = '' }
    try { $u.Doku = New-Doku } catch { Yaz-Gunluk "doku: $($_.Exception.Message)" }
    $u.LogoYol = Join-Path $Kok 'veri\gorsel_logo.txt'; if (-not ((Test-Path -LiteralPath $u.LogoYol) -and ('ATLogoPencere' -as [type]))) { $u.LogoYol = $null }

    # pencere simgesi: altin "AT"
    try {
        $sb = New-Object System.Drawing.Bitmap(64, 64); $g = [System.Drawing.Graphics]::FromImage($sb); $g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'AntiAlias'
        $g.Clear($r.Zemin); $g.DrawRectangle((New-Object System.Drawing.Pen($r.Altin, 4)), 2, 2, 59, 59)
        $so = New-Object System.Drawing.StringFormat; $so.Alignment = 'Center'; $so.LineAlignment = 'Center'
        $g.DrawString('AT', (Get-Yazi $global:ATYazitipi 24 'Bold'), (Get-Firca $r.Altin), (New-Object System.Drawing.RectangleF(0, 3, 64, 62)), $so)
        $g.Dispose(); $f.Icon = [System.Drawing.Icon]::FromHandle($sb.GetHicon())
    } catch { Yaz-Gunluk "simge: $($_.Exception.Message)" }

    # Turkce harfler secenegi Ayar penceresinde durur
    $u.Harf = New-Object System.Windows.Forms.CheckBox
    $u.Harf.AutoSize = $true; $u.Harf.ForeColor = $r.Yazi; $u.Harf.Location = New-Object System.Drawing.Point(18, 20)
    $harfAyar = Join-Path $Cikti 'turkce_harfler.txt'
    $u.Harf.Checked = (Test-Path -LiteralPath $harfAyar) -and (Read-Metin $harfAyar) -eq 'acik'

    # Durum satirlari
    $u.Satirlar = @( @('', '', $r.Soluk), @('', (Get-BaslaticiAdi), $r.Soluk), @('', '—', $r.Soluk), @('', '', $r.Soluk), @('', '', $r.Yesil) )

    # ---- zemin: altin cerceve, logo, alt yazi ----
    $f.Add_Paint({
        param($s, $e)
        try {
            $v = $global:AllodsUI; $r = $global:ATRenk; $g = $e.Graphics; $g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'AntiAlias'
            $w = $s.ClientSize.Width; $h = $s.ClientSize.Height
            $cer = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Point(0, 0)), (New-Object System.Drawing.Point($w, $h)), [System.Drawing.Color]::FromArgb(110, 84, 40), [System.Drawing.Color]::FromArgb(236, 196, 110))
            $g.FillRectangle($cer, 0, 0, $w, $h)
            $ic = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Point(0, 10)), (New-Object System.Drawing.Point(0, ($h - 10))), [System.Drawing.Color]::FromArgb(26, 21, 14), [System.Drawing.Color]::FromArgb(10, 8, 6))
            $g.FillRectangle($ic, 10, 10, $w - 20, $h - 20); if ($v.Doku) { $g.FillRectangle($v.Doku, 10, 10, $w - 20, $h - 20) }
            $g.DrawRectangle((New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(120, 92, 44), 1)), 10, 10, $w - 21, $h - 21)
            # logo: ALLODS / TRIUM LAUNCHER
            if (-not $v.LogoYol) {
                $lf = Get-Yazi $global:ATYazitipi 36 'Bold'
                $lb = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Point(0, 28)), (New-Object System.Drawing.Point(0, 76)), [System.Drawing.Color]::FromArgb(250, 224, 160), [System.Drawing.Color]::FromArgb(176, 124, 52))
                $g.DrawString('ALLODS', $lf, (Get-Firca ([System.Drawing.Color]::FromArgb(90, 0, 0, 0))), 37, 27)
                $g.DrawString('ALLODS', $lf, $lb, 34, 24)
                $g.DrawString('T R I U M   L A U N C H E R', (Get-Yazi $global:ATYazitipi 9.5 'Bold'), (Get-Firca $r.Turkuaz), 40, 76)
            }
            $so = New-Object System.Drawing.StringFormat; $so.Alignment = 'Center'
            $g.DrawString($global:ATMetin2[$global:ATDil].Alt, (Get-Yazi 'Constantia' 8.5), (Get-Firca $r.Soluk), (New-Object System.Drawing.RectangleF(0, 573, $w, 18)), $so)
            # durum yazisi ve ilerleme cubugu
            $g.DrawString($v.Durum, (Get-Yazi 'Constantia' 9.5), (Get-Firca $r.Yazi), 178, 494)
            $g.FillRectangle((Get-Firca ([System.Drawing.Color]::FromArgb(10, 8, 6))), 180, 516, 400, 22)
            $dolu = [int](396 * [Math]::Min(1.0, [double]$v.Ilerleme))
            if ($dolu -gt 0) {
                $mb = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Point(0, 518)), (New-Object System.Drawing.Point(0, 536)), [System.Drawing.Color]::FromArgb(255, 232, 160), [System.Drawing.Color]::FromArgb(176, 120, 36))
                $g.FillRectangle($mb, 182, 518, $dolu, 18)
                for ($x = 182 + 66; $x -lt 182 + $dolu; $x += 66) { $g.FillRectangle((Get-Firca ([System.Drawing.Color]::FromArgb(60, 40, 12))), $x, 518, 2, 18) }
            }
            $g.DrawRectangle((New-Object System.Drawing.Pen($r.Altin, 1.5)), 180, 516, 400, 22)
        } catch { Write-CizimHata $_ }
    })

    # ---- ust sag: simge dugmeleri ----
    $dugmeler = @(
        @{ Ad = 'DAdon'; Simge = [string][char]::ConvertFromUtf32(0x1F9E9); Is = { if ($global:AllodsUI.Kilit) { return }; if (Show-AddonPenceresi $global:AllodsUI.Form) { Update-AddonListesi } } }
        @{ Ad = 'DKlasor'; Simge = [string][char]::ConvertFromUtf32(0x1F4C1); Is = { $k = $global:AllodsUI.AddonKlasor; if (-not ($k -and (Test-Path -LiteralPath $k))) { $k = $Kok }; Start-Process explorer.exe "`"$k`"" } }
        @{ Ad = 'DAyar'; Simge = [string][char]0x2699; Is = { if (-not $global:AllodsUI.Kilit) { Show-AyarPenceresi } } }
        @{ Ad = 'DGunluk'; Simge = [string][char]::ConvertFromUtf32(0x1F4DC); Is = { if (Test-Path -LiteralPath $Gunluk) { Start-Process notepad.exe "`"$Gunluk`"" } } }
    )
    $x = 470
    foreach ($d in $dugmeler) {
        $p = New-Object System.Windows.Forms.Panel; $p.Size = New-Object System.Drawing.Size(56, 56); $p.Location = New-Object System.Drawing.Point($x, 34)
        $p.Region = New-Object System.Drawing.Region((New-Yuvarlak 0 0 56 56 8)); $p.Cursor = [System.Windows.Forms.Cursors]::Hand; $p.Tag = @{ Ad = $d.Ad; Simge = $d.Simge; Is = $d.Is; Ustte = $false }; Set-CiftTampon $p
        $p.Add_Paint({
            param($s, $e)
            try {
                $r = $global:ATRenk; $g = $e.Graphics; $g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'AntiAlias'; $t = $s.Tag
                $g.Clear([System.Drawing.Color]::FromArgb(24, 19, 12))
                $yol = New-Yuvarlak 1 1 53 53 7
                $ic = if ($t.Ustte) { [System.Drawing.Color]::FromArgb(70, 54, 26) } else { [System.Drawing.Color]::FromArgb(30, 24, 14) }
                $g.FillPath((Get-Firca $ic), $yol); $g.DrawPath((New-Object System.Drawing.Pen($r.Altin, $(if ($t.Ustte) { 2.5 } else { 1.5 }))), $yol)
                $so = New-Object System.Drawing.StringFormat; $so.Alignment = 'Center'
                $g.DrawString($t.Simge, (Get-Yazi 'Segoe UI Emoji' 15), (Get-Firca $r.Altin), (New-Object System.Drawing.RectangleF(0, 4, 56, 30)), $so)
                $g.DrawString($global:ATMetin2[$global:ATDil][$t.Ad], (Get-Yazi 'Constantia' 7.5), (Get-Firca $r.Yazi), (New-Object System.Drawing.RectangleF(0, 35, 56, 16)), $so)
            } catch { Write-CizimHata $_ }
        })
        $p.Add_MouseEnter({ param($s) $s.Tag.Ustte = $true; $s.Invalidate() })
        $p.Add_MouseLeave({ param($s) $s.Tag.Ustte = $false; $s.Invalidate() })
        $p.Add_Click({ param($s) try { & $s.Tag.Is } catch { Yaz-Gunluk "dugme: $($_.Exception.Message)"; [void][System.Windows.Forms.MessageBox]::Show($global:AllodsUI.Form, $_.Exception.Message, 'Allods Trium') } })
        $f.Controls.Add($p); $x += 66
    }

    # ---- afis: uc ucan ada (TR / EN / RU), secili dilin adasi parlar ----
    $u.Afis = New-Object System.Windows.Forms.Panel; $u.Afis.Size = New-Object System.Drawing.Size(706, 196); $u.Afis.Location = New-Object System.Drawing.Point(30, 106)
    Set-CiftTampon $u.Afis; $u.Afis.Cursor = [System.Windows.Forms.Cursors]::Hand
    $rnd = New-Object System.Random(7); $u.Yildiz = @(for ($i = 0; $i -lt 40; $i++) { @($rnd.Next(4, 700), $rnd.Next(4, 110), $rnd.Next(1, 3)) })
    # ada: dil, orta x, ust y, genislik, evre
    $u.Adalar = @( @{ Dil = 'tr'; X = 150; Y = 92; G = 150; E = 0.0; Agac = 2; Kule = $false }, @{ Dil = 'en'; X = 368; Y = 78; G = 190; E = 2.1; Agac = 0; Kule = $true }, @{ Dil = 'ru'; X = 563; Y = 122; G = 120; E = 4.2; Agac = 1; Kule = $false } )
    # afis resimleri: launcher klasorundeki afis*.png / afis*.jpg (yalnizca o bilgisayarda) ve veri\gorsel_afis*.txt (herkese).
    # Birden coksa 8 saniyede bir yumusak gecisle donerler; hic yoksa ucan adalar cizilir.
    $u.Afisler = New-Object System.Collections.ArrayList
    $kaynak = @(Get-ChildItem -LiteralPath (Join-Path $Kok 'veri') -Filter 'gorsel_afis*.txt' -File -ErrorAction SilentlyContinue | Sort-Object Name) + @(Get-ChildItem -LiteralPath $Kok -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^afis.*\.(png|jpg)$' } | Sort-Object Name)
    foreach ($d in $kaynak) {
        try {
            $bayt = if ($d.Extension -eq '.txt') { [Convert]::FromBase64String([IO.File]::ReadAllText($d.FullName).Trim()) } else { [IO.File]::ReadAllBytes($d.FullName) }
            $k = [System.Drawing.Image]::FromStream((New-Object IO.MemoryStream(,$bayt)))
            # bir kez 900 piksel genislige olceklenir; her karede bu kucuk kopyadan kesilir
            # afis boyutuna (706x196) bir kez, en iyi kaliteyle kesilir: her karede yeniden olceklenmez, titremez
            $oran = [Math]::Max(706.0 / $k.Width, 196.0 / $k.Height); $kw = 706 / $oran; $kh = 196 / $oran
            $kx = ($k.Width - $kw) / 2; $ky = [Math]::Max(0, [Math]::Min($k.Height - $kh, $k.Height * 0.42 - $kh / 2))
            $ab = New-Object System.Drawing.Bitmap(706, 196); $g = [System.Drawing.Graphics]::FromImage($ab); $g.InterpolationMode = 'HighQualityBicubic'; $g.PixelOffsetMode = 'HighQuality'
            $g.DrawImage($k, (New-Object System.Drawing.Rectangle(0, 0, 706, 196)), [float]$kx, [float]$ky, [float]$kw, [float]$kh, [System.Drawing.GraphicsUnit]::Pixel); $g.Dispose(); $k.Dispose()
            [void]$u.Afisler.Add(@{ R = $ab })
        } catch { Yaz-Gunluk "afis $($d.Name): $($_.Exception.Message)" }
    }
    $u.AfisResim = $u.Afisler.Count -gt 0
    # tek resmi cizer; $alfa < 1 ise saydam (gecis)
    $u.AfisCiz = {
        param($g, $a, $t, $alfa)
        $ia = New-Object System.Drawing.Imaging.ImageAttributes
        if ($alfa -lt 1) { $cm = New-Object System.Drawing.Imaging.ColorMatrix; $cm.Matrix33 = [float]$alfa; $ia.SetColorMatrix($cm) }
        $g.DrawImage($a.R, (New-Object System.Drawing.Rectangle(0, 0, 706, 196)), 0, 0, 706, 196, [System.Drawing.GraphicsUnit]::Pixel, $ia)
    }
    $u.Parcalar = @(for ($i = 0; $i -lt 26; $i++) { @{ X = $rnd.Next(0, 706); Y = $rnd.Next(0, 196); Hiz = 0.4 + $rnd.NextDouble(); Evre = $rnd.NextDouble() * 6.28; Boy = 3 + $rnd.Next(0, 5); Tur = $(if ($i % 3 -eq 0) { 0 } else { 1 }) } })
    $u.Afis.Add_Paint({
        param($s, $e)
        try {
            $v = $global:AllodsUI; $r = $global:ATRenk; $g = $e.Graphics; $g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'AntiAlias'
            $w = 706; $h = 196; $t = ([DateTime]::Now - $v.Zaman0).TotalSeconds
            if ($v.AfisResim) {
                # 8 saniyede bir sonraki resme 1.2 saniyelik yumusak gecis
                $n = $v.Afisler.Count; $sira = [int][Math]::Floor($t / 8); $ic = $t - $sira * 8
                & $v.AfisCiz $g $v.Afisler[$sira % $n] $t 1.0
                if ($n -gt 1 -and $ic -gt 6.8) { & $v.AfisCiz $g $v.Afisler[($sira + 1) % $n] $t (($ic - 6.8) / 1.2) }
                # alt kenar karartma: yazilar okunsun, yuz acik kalsin
                $kb = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Point(0, 108)), (New-Object System.Drawing.Point(0, 198)), [System.Drawing.Color]::FromArgb(0, 10, 8, 6), [System.Drawing.Color]::FromArgb(200, 10, 8, 6))
                $g.FillRectangle($kb, 0, 110, $w, 86)
            } else {
                # gokyuzu: lacivert -> mor -> turuncu
                $gb = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Point(0, 0)), (New-Object System.Drawing.Point(0, $h)), [System.Drawing.Color]::Black, [System.Drawing.Color]::Black)
                $cb = New-Object System.Drawing.Drawing2D.ColorBlend(4)
                $cb.Colors = @([System.Drawing.Color]::FromArgb(22, 22, 58), [System.Drawing.Color]::FromArgb(58, 40, 88), [System.Drawing.Color]::FromArgb(150, 80, 90), [System.Drawing.Color]::FromArgb(236, 150, 70))
                $cb.Positions = [float[]]@(0, 0.45, 0.75, 1); $gb.InterpolationColors = $cb
                $g.FillRectangle($gb, 0, 0, $w, $h)
                foreach ($y in $v.Yildiz) { $a = [int](140 + 100 * [Math]::Sin($t * 1.5 + $y[0])); $g.FillEllipse((Get-Firca ([System.Drawing.Color]::FromArgb([int][Math]::Max(0, [Math]::Min(255, $a)), 255, 255, 255))), [int]$y[0], [int]$y[1], [int]$y[2], [int]$y[2]) }
                foreach ($ada in $v.Adalar) {
                    $oy = [float](4 * [Math]::Sin($t * 1.6 + $ada.E)); $cx = [float]$ada.X; $ty = [float]($ada.Y + $oy); $yg = [float]($ada.G / 2)
                    if ($ada.Dil -eq $global:ATDil) {
                        # parilti
                        $pp = New-Object System.Drawing.Drawing2D.GraphicsPath; $pp.AddEllipse($cx - $yg * 1.6, $ty - 70, $yg * 3.2, 170)
                        $pb = New-Object System.Drawing.Drawing2D.PathGradientBrush($pp); $pb.CenterColor = [System.Drawing.Color]::FromArgb(150, 255, 214, 130); $pb.SurroundColors = @([System.Drawing.Color]::FromArgb(0, 255, 200, 120))
                        $g.FillPath($pb, $pp)
                    }
                    # kaya govdesi
                    $govde = [System.Drawing.PointF[]]@((New-Object System.Drawing.PointF(($cx - $yg), ($ty + 6))), (New-Object System.Drawing.PointF(($cx + $yg), ($ty + 6))), (New-Object System.Drawing.PointF(($cx + $yg * 0.55), ($ty + 40))), (New-Object System.Drawing.PointF(($cx + $yg * 0.1), ($ty + 62))), (New-Object System.Drawing.PointF(($cx - $yg * 0.25), ($ty + 52))), (New-Object System.Drawing.PointF(($cx - $yg * 0.6), ($ty + 36))))
                    $kb = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.PointF(0, $ty)), (New-Object System.Drawing.PointF(0, ($ty + 62))), [System.Drawing.Color]::FromArgb(78, 62, 100), [System.Drawing.Color]::FromArgb(36, 28, 52))
                    $g.FillPolygon($kb, $govde)
                    # cimen
                    $g.FillEllipse((Get-Firca ([System.Drawing.Color]::FromArgb(64, 120, 50))), $cx - $yg, $ty - 2, $yg * 2, 16)
                    $g.FillEllipse((Get-Firca ([System.Drawing.Color]::FromArgb(104, 168, 70))), $cx - $yg + 4, $ty - 3, $yg * 2 - 8, 11)
                    for ($i = 0; $i -lt $ada.Agac; $i++) {
                        $ax = $cx - $yg * 0.55 + $i * 30; $ay = $ty + 2
                        $g.FillPolygon((Get-Firca ([System.Drawing.Color]::FromArgb(34, 80, 44))), [System.Drawing.PointF[]]@((New-Object System.Drawing.PointF($ax, ($ay - 30 + $i * 6))), (New-Object System.Drawing.PointF(($ax - 9), $ay)), (New-Object System.Drawing.PointF(($ax + 9), $ay))))
                    }
                    if ($ada.Kule) {
                        $g.FillRectangle((Get-Firca ([System.Drawing.Color]::FromArgb(214, 200, 176))), $cx - 5, $ty - 28, 10, 30)
                        $g.FillPolygon((Get-Firca ([System.Drawing.Color]::FromArgb(150, 70, 60))), [System.Drawing.PointF[]]@((New-Object System.Drawing.PointF($cx, ($ty - 48))), (New-Object System.Drawing.PointF(($cx - 9), ($ty - 26))), (New-Object System.Drawing.PointF(($cx + 9), ($ty - 26)))))
                    }
                    $so = New-Object System.Drawing.StringFormat; $so.Alignment = 'Center'
                    $g.DrawString($ada.Dil.ToUpperInvariant(), (Get-Yazi $global:ATYazitipi 11 'Bold'), (Get-Firca ([System.Drawing.Color]::FromArgb(240, 236, 228))), (New-Object System.Drawing.RectangleF(($cx - 40), ($ty + 16), 80, 22)), $so)
                }
            }
            # isik huzmesi: 9 saniyede bir afisin ustunden gecer
            $hx = [float]((($t * 110) % ($w + 900)) - 300)
            $hb = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.PointF($hx, 0)), (New-Object System.Drawing.PointF(($hx + 180), 60)), [System.Drawing.Color]::FromArgb(0, 255, 220, 150), [System.Drawing.Color]::FromArgb(0, 255, 220, 150))
            $hc = New-Object System.Drawing.Drawing2D.ColorBlend(3); $hc.Colors = @([System.Drawing.Color]::FromArgb(0, 255, 220, 150), [System.Drawing.Color]::FromArgb(50, 255, 230, 170), [System.Drawing.Color]::FromArgb(0, 255, 220, 150)); $hc.Positions = [float[]]@(0, 0.5, 1); $hb.InterpolationColors = $hc
            $g.FillRectangle($hb, 0, 0, $w, $h)
            # suzulen cicek yapraklari ve kivilcimlar
            foreach ($p in $v.Parcalar) {
                $px = [float](((($p.X + $t * $p.Hiz * 14) % ($w + 40)) + $w + 40) % ($w + 40) - 20)
                $py = [float](((($p.Y - $t * $p.Hiz * 5 + 14 * [Math]::Sin($t * 0.8 + $p.Evre)) % ($h + 40)) + $h + 40) % ($h + 40) - 20)
                $al = [int](120 + 100 * [Math]::Sin($t * 1.3 + $p.Evre)); $al = [Math]::Max(30, [Math]::Min(230, $al))
                if ($p.Tur -eq 0) {
                    $g.TranslateTransform($px, $py); $g.RotateTransform([float](($t * 40 * $p.Hiz + $p.Evre * 57) % 360))
                    $yb = Get-Firca ([System.Drawing.Color]::FromArgb($al, 255, 236, 180)); $bo = [float]$p.Boy
                    for ($k = 0; $k -lt 5; $k++) { $g.RotateTransform(72); $g.FillEllipse($yb, [float](-$bo / 4), [float](-$bo), [float]($bo / 2), $bo) }
                    $g.FillEllipse((Get-Firca ([System.Drawing.Color]::FromArgb($al, 255, 200, 110))), [float](-$bo / 5), [float](-$bo / 5), [float]($bo / 2.5), [float]($bo / 2.5))
                    $g.ResetTransform()
                } else {
                    $g.FillEllipse((Get-Firca ([System.Drawing.Color]::FromArgb([int]($al / 3), 255, 190, 90))), [float]($px - 4), [float]($py - 4), 8, 8)
                    $g.FillEllipse((Get-Firca ([System.Drawing.Color]::FromArgb($al, 255, 244, 210))), [float]($px - 1.5), [float]($py - 1.5), 3, 3)
                }
            }
            # hos geldin yazisi
            $so = New-Object System.Drawing.StringFormat; $so.Alignment = 'Far'
            $hy = $(if ($v.AfisResim) { 146 } else { 16 }); $hf = Get-Yazi 'Gabriola' $(if ($v.AfisResim) { 26 } else { 30 }) 'Bold'; $hr = New-Object System.Drawing.RectangleF(0, $hy, ($w - 22), 40)
            $g.DrawString($global:ATMetin2[$global:ATDil].Hosgeldin, $hf, (Get-Firca ([System.Drawing.Color]::FromArgb(140, 0, 0, 0))), (New-Object System.Drawing.RectangleF(2, ($hy + 2), ($w - 22), 40)), $so)
            $g.DrawString($global:ATMetin2[$global:ATDil].Hosgeldin, $hf, (Get-Firca ([System.Drawing.Color]::FromArgb(250, 214, 120))), $hr, $so)
            # secili dil etiketi
            $et = "$($global:ATMetin2[$global:ATDil].SeciliDil): $($global:ATDiller[$global:ATDil]) · $($global:ATKisa[$global:ATDil])"
            $ef = Get-Yazi 'Constantia' 9.5; $eb = $g.MeasureString($et, $ef)
            $g.FillRectangle((Get-Firca ([System.Drawing.Color]::FromArgb(170, 24, 20, 24))), 24, 154, $eb.Width + 18, 26)
            $g.FillRectangle((Get-Firca $r.Altin), 24, 154, 3, 26)
            $g.DrawString($et, $ef, (Get-Firca ([System.Drawing.Color]::FromArgb(240, 232, 214))), 34, 158)
            $g.DrawRectangle((New-Object System.Drawing.Pen($r.Altin, 3)), 1, 1, $w - 3, $h - 3)
        } catch { Write-CizimHata $_ }
    })
    # adaya tiklayinca o dil secilir
    $u.Afis.Add_MouseClick({
        param($s, $e)
        try {
            $v = $global:AllodsUI; if ($v.Kilit -or $v.AfisResim) { return }
            foreach ($ada in $v.Adalar) { if ([Math]::Abs($e.X - $ada.X) -lt $ada.G / 2 -and $e.Y -gt $ada.Y - 40 -and $e.Y -lt $ada.Y + 64) { Set-PencereDili $ada.Dil } }
        } catch { Yaz-Gunluk "ada: $($_.Exception.Message)" }
    })
    $f.Controls.Add($u.Afis)

    # ---- panel cizimi: baslik serit + cerceve ----
    $u.PanelCiz = {
        param($g, $w, $h, $baslik)
        $r = $global:ATRenk
        $g.Clear([System.Drawing.Color]::FromArgb(20, 16, 11)); if ($global:AllodsUI.Doku) { $g.FillRectangle($global:AllodsUI.Doku, 0, 0, $w, $h) }
        $bb = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Point(0, 0)), (New-Object System.Drawing.Point(0, 28)), [System.Drawing.Color]::FromArgb(70, 52, 24), [System.Drawing.Color]::FromArgb(30, 24, 14))
        $g.FillRectangle($bb, 0, 0, $w, 28)
        $g.DrawLine((New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(190, 160, 80), 1)), 0, 28, $w, 28)
        $g.DrawString($baslik, (Get-Yazi $global:ATYazitipi 11 'Bold'), (Get-Firca $r.Altin), 12, 4)
        $g.DrawRectangle((New-Object System.Drawing.Pen($r.Cizgi, 1.5)), 0, 0, $w - 1, $h - 1)
    }

    # ---- addon paneli ----
    $u.AddonKutu = New-Object System.Windows.Forms.Panel; $u.AddonKutu.Size = New-Object System.Drawing.Size(254, 140); $u.AddonKutu.Location = New-Object System.Drawing.Point(30, 310)
    Set-CiftTampon $u.AddonKutu
    $u.AddonKutu.Add_Paint({
        param($s, $e)
        try {
            $v = $global:AllodsUI; $r = $global:ATRenk; $g = $e.Graphics; $g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'ClearTypeGridFit'; $n = $global:ATMetin2[$global:ATDil]
            & $v.PanelCiz $g 254 140 "$($n.AddonBaslik) · $($global:ATDiller[$global:ATDil])"
            $yf = Get-Yazi 'Constantia' 9.5; $y = 32
            $liste = @($v.Addonlar)
            for ($i = $v.AddonKayma; $i -lt [Math]::Min($liste.Count, $v.AddonKayma + 4); $i++) {
                $a = $liste[$i]; $isaret = if ($a.Acik) { [string][char]0x2611 } else { [string][char]0x2610 }
                $g.DrawString("$isaret $([IO.Path]::GetFileNameWithoutExtension($a.Ad))", $yf, (Get-Firca $(if ($a.Acik) { $r.Yazi } else { $r.Soluk })), 12, $y); $y += 21
            }
            $kl = if ($v.AddonKlasor) { Split-Path -Leaf $v.AddonKlasor } else { '' }
            $alt = if ($liste.Count) { "$kl · $($liste.Count) addon" } else { "$kl · $($n.AddonYok)" }
            if ($liste.Count -gt 4) { $alt += "   ($($v.AddonKayma + 1)-$([Math]::Min($liste.Count, $v.AddonKayma + 4)))" }
            $g.DrawString($alt, (Get-Yazi 'Constantia' 9.5 'Bold'), (Get-Firca $r.Yesil), 12, 116)
        } catch { Write-CizimHata $_ }
    })
    # tiklanan addon acilir / kapanir (addon_ayar.json'a yazilir)
    $u.AddonKutu.Add_MouseClick({
        param($s, $e)
        try {
            $v = $global:AllodsUI; if ($v.Kilit -or $e.Y -lt 32 -or $e.Y -ge 116) { return }
            $i = $v.AddonKayma + [int][Math]::Floor(($e.Y - 32) / 21); if ($i -ge @($v.Addonlar).Count -or $i -ge $v.AddonKayma + 4) { return }
            $a = $v.Addonlar[$i]; $a.Acik = -not $a.Acik
            $ayar = Get-AddonAyar; $ayar[$global:ATDil].Kapali = @($v.Addonlar | Where-Object { -not $_.Acik } | ForEach-Object { $_.Ad }); Save-AddonAyar $ayar
            $s.Invalidate()
        } catch { Yaz-Gunluk "addon isareti: $($_.Exception.Message)" }
    })
    $u.AddonKutu.Add_MouseEnter({ param($s) $s.Focus() })
    $u.AddonKutu.Add_MouseWheel({
        param($s, $e)
        $v = $global:AllodsUI; $n = @($v.Addonlar).Count
        $v.AddonKayma = [Math]::Max(0, [Math]::Min([Math]::Max(0, $n - 4), $v.AddonKayma - [Math]::Sign($e.Delta))); $s.Invalidate()
    })
    $f.Controls.Add($u.AddonKutu)

    # ---- durum paneli ----
    $u.DurumKutu = New-Object System.Windows.Forms.Panel; $u.DurumKutu.Size = New-Object System.Drawing.Size(440, 140); $u.DurumKutu.Location = New-Object System.Drawing.Point(294, 310)
    Set-CiftTampon $u.DurumKutu
    $u.DurumKutu.Add_Paint({
        param($s, $e)
        try {
            $v = $global:AllodsUI; $r = $global:ATRenk; $g = $e.Graphics; $g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'ClearTypeGridFit'
            & $v.PanelCiz $g 440 140 $global:ATMetin2[$global:ATDil].Durum
            $yf = Get-Yazi 'Constantia' 9.5; $sag = New-Object System.Drawing.StringFormat; $sag.Alignment = 'Far'; $y = 32
            foreach ($sat in $v.Satirlar) {
                $g.DrawString($sat[0], $yf, (Get-Firca $r.Yazi), 12, $y)
                $g.DrawString($sat[1], $yf, (Get-Firca $sat[2]), (New-Object System.Drawing.RectangleF(200, $y, 226, 20)), $sag); $y += 21
            }
        } catch { Write-CizimHata $_ }
    })
    $f.Controls.Add($u.DurumKutu)

    # ---- dil dugmeleri: kabartmali; fare ustune gelince hafifce kalkar ve parlar ----
    $y = 462
    foreach ($kod in $global:ATDiller.Keys) {
        $d = New-Object System.Windows.Forms.Panel; $d.Size = New-Object System.Drawing.Size(140, 40); $d.Location = New-Object System.Drawing.Point(24, $y)
        $d.Tag = @{ Kod = $kod; Ustte = $false; Kalk = 0.0 }; $d.Cursor = [System.Windows.Forms.Cursors]::Hand; Set-CiftTampon $d
        $d.Add_Paint({
            param($s, $e)
            try {
                $r = $global:ATRenk; $g = $e.Graphics; $g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'AntiAlias'; $sec = $s.Tag.Kod -eq $global:ATDil
                $g.Clear([System.Drawing.Color]::FromArgb(14, 11, 8)); $k = [float]$s.Tag.Kalk; $oy = 4 - 3 * $k
                # golge
                $g.FillPath((Get-Firca ([System.Drawing.Color]::FromArgb([int](90 + 60 * $k), 0, 0, 0))), (New-Yuvarlak 9 ([int]($oy + 4)) 124 31 6))
                if ($sec -or $k -gt 0.05) {
                    $pp = New-Object System.Drawing.Drawing2D.GraphicsPath; $pp.AddEllipse(0, [float]($oy - 4), 140, 42)
                    $pb = New-Object System.Drawing.Drawing2D.PathGradientBrush($pp); $pb.CenterColor = [System.Drawing.Color]::FromArgb([int]($(if ($sec) { 90 } else { 0 }) + 70 * $k), 240, 184, 74); $pb.SurroundColors = @([System.Drawing.Color]::FromArgb(0, 240, 184, 74))
                    $g.FillPath($pb, $pp)
                }
                $yol = New-Yuvarlak 6 ([int]$oy) 128 30 6
                if ($sec) { $c1 = [System.Drawing.Color]::FromArgb(255, 240, 184); $c2 = [System.Drawing.Color]::FromArgb(168, 116, 31) } else { $c1 = [System.Drawing.Color]::FromArgb([int](42 + 20 * $k), [int](36 + 16 * $k), 24); $c2 = [System.Drawing.Color]::FromArgb(18, 15, 10) }
                $b = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.PointF(0, $oy)), (New-Object System.Drawing.PointF(0, ($oy + 30))), $c1, $c2)
                if ($sec) { $cb = New-Object System.Drawing.Drawing2D.ColorBlend(4); $cb.Colors = @($c1, [System.Drawing.Color]::FromArgb(226, 176, 79), [System.Drawing.Color]::FromArgb(168, 116, 31), [System.Drawing.Color]::FromArgb(201, 146, 54)); $cb.Positions = [float[]]@(0, 0.45, 0.56, 1); $b.InterpolationColors = $cb }
                $g.FillPath($b, $yol)
                # ust parlak cizgi, alt koyu kenar: kabartma
                $g.DrawLine((New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb($(if ($sec) { 230 } else { 50 }), 255, 255, 255), 1)), 12, [float]($oy + 1.5), 128, [float]($oy + 1.5))
                $g.DrawLine((New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(150, 0, 0, 0), 2)), 12, [float]($oy + 28), 128, [float]($oy + 28))
                $g.DrawPath((New-Object System.Drawing.Pen($(if ($sec -or $k -gt 0.5) { [System.Drawing.Color]::FromArgb(255, 227, 154) } else { [System.Drawing.Color]::FromArgb(122, 95, 42) }), 1.2)), $yol)
                $so = New-Object System.Drawing.StringFormat; $so.Alignment = 'Center'; $so.LineAlignment = 'Center'
                $g.DrawString($global:ATDiller[$s.Tag.Kod], (Get-Yazi $global:ATYazitipi 11 'Bold'), (Get-Firca $(if ($sec) { [System.Drawing.Color]::FromArgb(28, 18, 6) } elseif ($k -gt 0.5) { [System.Drawing.Color]::FromArgb(255, 227, 154) } else { $r.Yazi })), (New-Object System.Drawing.RectangleF(6, $oy, 128, 30)), $so)
            } catch { Write-CizimHata $_ }
        })
        $d.Add_MouseEnter({ param($s) $s.Tag.Ustte = $true })
        $d.Add_MouseLeave({ param($s) $s.Tag.Ustte = $false })
        $d.Add_Click({ param($s) try { if (-not $global:AllodsUI.Kilit) { Set-PencereDili $s.Tag.Kod } } catch { Yaz-Gunluk "dil dugmesi: $($_.Exception.Message)" } })
        $f.Controls.Add($d); $u.Diller[$kod] = $d; $y += 42
    }

    # ---- altin "OYNA" plakasi: nefes alir gibi parlar, ustunden isik gecer; fare ustundeyken buyur ----
    $u.Baslat = New-Object System.Windows.Forms.Panel; $u.Baslat.Size = New-Object System.Drawing.Size(166, 100); $u.Baslat.Location = New-Object System.Drawing.Point(584, 466)
    $u.Baslat.Cursor = [System.Windows.Forms.Cursors]::Hand; Set-CiftTampon $u.Baslat; $u.Baslat.Tag = @{ Ustte = $false; Kalk = 0.0 }
    $u.Baslat.Add_MouseEnter({ param($s) $s.Tag.Ustte = $true })
    $u.Baslat.Add_MouseLeave({ param($s) $s.Tag.Ustte = $false })
    $u.Baslat.Add_Paint({
        param($s, $e)
        try {
            $v = $global:AllodsUI; $g = $e.Graphics; $g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'AntiAlias'
            $g.Clear([System.Drawing.Color]::FromArgb(12, 10, 7))
            $t = ([DateTime]::Now - $v.Zaman0).TotalSeconds; $n = if ($v.Kilit) { 0.1 } else { 0.5 - 0.5 * [Math]::Cos($t * 2 * [Math]::PI / 2.4) }
            $k = [float]$s.Tag.Kalk; $b = 1 + 0.03 * $n + 0.04 * $k
            $pw = [float](150 * $b); $ph = [float](64 * $b); $px = [float](83 - $pw / 2); $py = [float](50 - $ph / 2)
            # parilti
            $gp = New-Object System.Drawing.Drawing2D.GraphicsPath; $gp.AddEllipse([float]($px - 16), [float]($py - 20), [float]($pw + 32), [float]($ph + 40))
            $gb = New-Object System.Drawing.Drawing2D.PathGradientBrush($gp); $gb.CenterColor = [System.Drawing.Color]::FromArgb([int](60 + 130 * $n + 50 * $k), 255, 196, 90); $gb.SurroundColors = @([System.Drawing.Color]::FromArgb(0, 255, 196, 90))
            $g.FillPath($gb, $gp)
            $g.FillPath((Get-Firca ([System.Drawing.Color]::FromArgb(150, 0, 0, 0))), (New-Yuvarlak ([int]$px + 2) ([int]$py + 6) ([int]$pw) ([int]$ph) 7))
            $yol = New-Yuvarlak ([int]$px) ([int]$py) ([int]$pw) ([int]$ph) 7
            $lb = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.PointF(0, $py)), (New-Object System.Drawing.PointF(0, ($py + $ph))), [System.Drawing.Color]::White, [System.Drawing.Color]::Black)
            $cb = New-Object System.Drawing.Drawing2D.ColorBlend(4); $p = [int](20 * $n)
            $cb.Colors = @([System.Drawing.Color]::FromArgb(255, 243, 196), [System.Drawing.Color]::FromArgb(240, [Math]::Min(255, 195 + $p), 90), [System.Drawing.Color]::FromArgb(182, 125, 34), [System.Drawing.Color]::FromArgb(217, 164, 65)); $cb.Positions = [float[]]@(0, 0.4, 0.6, 1)
            $lb.InterpolationColors = $cb; $g.FillPath($lb, $yol)
            # isik huzmesi: 2.4 saniyede bir soldan saga gecer
            $g.SetClip($yol); $hx = [float]($px - 60 + (($t % 2.4) / 2.4) * ($pw + 120))
            $sb = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.PointF($hx, 0)), (New-Object System.Drawing.PointF(($hx + 50), 0)), [System.Drawing.Color]::FromArgb(0, 255, 255, 255), [System.Drawing.Color]::FromArgb(0, 255, 255, 255))
            $sc = New-Object System.Drawing.Drawing2D.ColorBlend(3); $sc.Colors = @([System.Drawing.Color]::FromArgb(0, 255, 255, 255), [System.Drawing.Color]::FromArgb(170, 255, 255, 255), [System.Drawing.Color]::FromArgb(0, 255, 255, 255)); $sc.Positions = [float[]]@(0, 0.5, 1); $sb.InterpolationColors = $sc
            $g.FillRectangle($sb, $hx, $py, 50, $ph); $g.ResetClip()
            # kabartma: ust beyaz cizgi, alt koyu kenar, ic cerceve
            $g.DrawLine((New-Object System.Drawing.Pen([System.Drawing.Color]::White, 1.5)), [float]($px + 6), [float]($py + 2), [float]($px + $pw - 6), [float]($py + 2))
            $g.DrawLine((New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(107, 69, 16), 3)), [float]($px + 6), [float]($py + $ph - 2.5), [float]($px + $pw - 6), [float]($py + $ph - 2.5))
            $g.DrawPath((New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 242, 192), 1.5)), $yol)
            $g.DrawPath((New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(110, 107, 69, 16), 1)), (New-Yuvarlak ([int]$px + 5) ([int]$py + 5) ([int]$pw - 10) ([int]$ph - 10) 5))
            # yukselen kivilcimlar
            for ($i = 0; $i -lt 10; $i++) {
                $a = (($t * 0.45 + $i / 10.0) % 1.0); $kx = [float](14 + (($i * 53) % 150)); $ky = [float](96 - $a * 70)
                $g.FillEllipse((Get-Firca ([System.Drawing.Color]::FromArgb([int](220 * (1 - $a)), 255, 233, 168))), $kx, $ky, 3, 3)
            }
            $so = New-Object System.Drawing.StringFormat; $so.Alignment = 'Center'; $so.LineAlignment = 'Center'
            $yazi = @{ tr = 'OYNA'; en = 'PLAY'; ru = 'ИГРАТЬ' }[$global:ATDil]; $yf = Get-Yazi $global:ATYazitipi ([float](20 * $b)) 'Bold'; $yr = New-Object System.Drawing.RectangleF($px, $py, $pw, $ph)
            $g.DrawString($yazi, $yf, (Get-Firca ([System.Drawing.Color]::FromArgb(120, 255, 246, 210))), (New-Object System.Drawing.RectangleF($px, ($py + 1.5), $pw, $ph)), $so)
            $g.DrawString($yazi, $yf, (Get-Firca ([System.Drawing.Color]::FromArgb(40, 24, 6))), $yr, $so)
        } catch { Write-CizimHata $_ }
    })
    $u.Baslat.Add_Click({ try { if (-not $global:AllodsUI.Kilit) { $global:AllodsUI.Form.Tag = $global:ATDil } } catch { Yaz-Gunluk "baslat dugmesi: $($_.Exception.Message)" } })
    $f.Controls.Add($u.Baslat)
    # baslik cubugu yok: pencere bos bir yerinden tutulup suruklenir; sag ustte kucult ve kapat dugmeleri
    if (-not ('ATPencere' -as [type])) { Add-Type -Namespace '' -Name 'ATPencere' -MemberDefinition '[DllImport("user32.dll")] public static extern bool ReleaseCapture(); [DllImport("user32.dll")] public static extern System.IntPtr SendMessage(System.IntPtr h, int m, int w, int l);' }
    $f.Add_MouseDown({ param($s, $e) if ($e.Button -eq 'Left') { [void][ATPencere]::ReleaseCapture(); [void][ATPencere]::SendMessage($s.Handle, 0xA1, 2, 0) } })
    foreach ($d in @(@{ X = 702; Y = '—'; Is = 'kucult' }, @{ X = 728; Y = '✕'; Is = 'kapat' })) {
        $l = New-Object System.Windows.Forms.Label; $l.Text = $d.Y; $l.Tag = $d.Is; $l.Size = New-Object System.Drawing.Size(24, 20); $l.Location = New-Object System.Drawing.Point($d.X, 11)
        $l.TextAlign = 'MiddleCenter'; $l.Font = Get-Yazi 'Segoe UI' 10 'Bold'; $l.ForeColor = $global:ATRenk.Altin; $l.BackColor = [System.Drawing.Color]::FromArgb(26, 21, 14); $l.Cursor = 'Hand'
        $l.Add_MouseEnter({ param($s, $e) $s.ForeColor = [System.Drawing.Color]::White; $s.BackColor = $(if ($s.Tag -eq 'kapat') { [System.Drawing.Color]::FromArgb(170, 40, 30) } else { [System.Drawing.Color]::FromArgb(70, 54, 26) }) })
        $l.Add_MouseLeave({ param($s, $e) $s.ForeColor = $global:ATRenk.Altin; $s.BackColor = [System.Drawing.Color]::FromArgb(26, 21, 14) })
        $l.Add_Click({ param($s, $e) if ($s.Tag -eq 'kapat') { $global:AllodsUI.Form.Close() } else { $global:AllodsUI.Form.WindowState = 'Minimized' } })
        $f.Controls.Add($l)
    }
    # Enter = Oyunu baslat
    $f.KeyPreview = $true
    $f.Add_KeyDown({ param($s, $e) if ($e.KeyCode -eq 'Return' -and -not $global:AllodsUI.Kilit) { $s.Tag = $global:ATDil } elseif ($e.KeyCode -eq 'Escape') { $s.Close() } })

    # ---- canlandirma: adalar suzulur, dugme nabiz atar ----
    $u.Zaman = New-Object System.Windows.Forms.Timer; $u.Zaman.Interval = 50
    $u.Zaman.Add_Tick({
        try {
            $v = $global:AllodsUI; $v.Afis.Invalidate(); $v.Baslat.Invalidate()
            foreach ($c in @(@($v.Diller.Values) + $v.Baslat)) {
                $hedef = if ($c.Tag.Ustte) { 1.0 } else { 0.0 }; $k = [double]$c.Tag.Kalk
                if ([Math]::Abs($hedef - $k) -gt 0.01) { $c.Tag.Kalk = $k + ($hedef - $k) * 0.35; if ($c -ne $v.Baslat) { $c.Invalidate() } }
            }
        } catch {}
    })
    $u.Zaman.Start()
    $f.Add_FormClosed({ try { $global:AllodsUI.Zaman.Stop() } catch {} })

    if ($onceki -notin $global:ATDiller.Keys) { $onceki = 'tr' }
    Set-PencereDili $onceki
    $f.Add_FormClosing({ param($s, $e) if (-not $s.Tag) { $s.Tag = 'iptal' } })
    $f.Show(); $f.Activate()
    if ($u.LogoYol) { try { $u.Logo = [ATLogoPencere]::new($f, [string[]][IO.File]::ReadAllLines($u.LogoYol), -90, -90, 590, 260); $u.Logo.Baslat() } catch { Yaz-Gunluk "logo: $($_.Exception.Message)"; $u.LogoYol = $null; $f.Invalidate() } }
    $f
}

# Ayar penceresi: Turkce harfler secenegi
function Show-AyarPenceresi {
    $r = $global:ATRenk; $n = $global:ATMetin2[$global:ATDil]; $u = $global:AllodsUI
    $f = New-Object System.Windows.Forms.Form
    $f.Text = $n.AyarBaslik; $f.StartPosition = 'CenterParent'; $f.FormBorderStyle = 'FixedDialog'; $f.MaximizeBox = $false; $f.MinimizeBox = $false
    $f.ClientSize = New-Object System.Drawing.Size(420, 110); $f.Font = Get-Yazi 'Constantia' 10; $f.BackColor = $r.Zemin; $f.ForeColor = $r.Yazi
    $kutu = New-Object System.Windows.Forms.CheckBox; $kutu.AutoSize = $true; $kutu.Location = New-Object System.Drawing.Point(18, 20)
    $kutu.Text = $global:ATMetin[$global:ATDil].Harf; $kutu.Checked = $u.Harf.Checked; $f.Controls.Add($kutu)
    $tamam = New-Object System.Windows.Forms.Button; $tamam.Text = $n.Tamam; $tamam.DialogResult = 'OK'; Set-Dugme $tamam $true
    $tamam.Location = New-Object System.Drawing.Point(300, 66); $tamam.Size = New-Object System.Drawing.Size(105, 32); $f.Controls.Add($tamam); $f.AcceptButton = $tamam
    if ($f.ShowDialog($u.Form) -eq 'OK') { $u.Harf.Checked = $kutu.Checked }
}

# "Addonlari kur" penceresi: her dil icin klasor secilir, klasordeki addonlar listelenir, kurulacaklar isaretlenir.
# Ayar cikti\addon_ayar.json'a yazilir; addonlar oyun acilirken (Baslat.ps1 -> Set-Addonlar) kurulur. Pencere dili ana pencerenin dilidir.
function Show-AddonPenceresi($sahip) {
    $r = $global:ATRenk; $m = $global:ATMetin[$global:ATDil]
    $ayar = Get-AddonAyar
    $f = New-Object System.Windows.Forms.Form
    $f.Text = $m.AdPencere; $f.StartPosition = 'CenterParent'; $f.FormBorderStyle = 'FixedDialog'; $f.MaximizeBox = $false; $f.MinimizeBox = $false
    $f.ClientSize = New-Object System.Drawing.Size(580, 440); $f.Font = New-Object System.Drawing.Font('Constantia', 10); $f.BackColor = $r.Zemin; $f.ForeColor = $r.Yazi
    $bilgi = New-Object System.Windows.Forms.Label
    $bilgi.Text = $m.AdBilgi; $bilgi.Location = New-Object System.Drawing.Point(15, 10); $bilgi.Size = New-Object System.Drawing.Size(550, 48); $f.Controls.Add($bilgi)
    $sekmeler = New-Object System.Windows.Forms.TabControl
    $sekmeler.Location = New-Object System.Drawing.Point(15, 62); $sekmeler.Size = New-Object System.Drawing.Size(550, 320); $f.Controls.Add($sekmeler)
    $durum = @{}
    foreach ($d in $AddonDiller) {
        $t = New-Object System.Windows.Forms.TabPage; $t.Text = $global:ATDiller[$d]; $t.BackColor = $r.Panel; $t.ForeColor = $r.Yazi; [void]$sekmeler.TabPages.Add($t)
        $kutu = New-Object System.Windows.Forms.TextBox; $kutu.Location = New-Object System.Drawing.Point(8, 10); $kutu.Size = New-Object System.Drawing.Size(410, 26)
        $kutu.Text = $ayar[$d].Klasor; $kutu.BackColor = $r.Zemin; $kutu.ForeColor = $r.Yazi; $t.Controls.Add($kutu)
        $goz = New-Object System.Windows.Forms.Button; $goz.Text = $m.Gozat; $goz.Location = New-Object System.Drawing.Point(424, 8); $goz.Size = New-Object System.Drawing.Size(108, 28); Set-Dugme $goz $false; $t.Controls.Add($goz)
        $liste = New-Object System.Windows.Forms.CheckedListBox; $liste.CheckOnClick = $true; $liste.BackColor = $r.Zemin; $liste.ForeColor = $r.Yazi; $liste.BorderStyle = 'FixedSingle'
        $liste.Location = New-Object System.Drawing.Point(8, 44); $liste.Size = New-Object System.Drawing.Size(524, 226); $t.Controls.Add($liste)
        $not = New-Object System.Windows.Forms.Label; $not.AutoSize = $false; $not.Location = New-Object System.Drawing.Point(8, 276); $not.Size = New-Object System.Drawing.Size(524, 20)
        $not.ForeColor = $r.Soluk; $t.Controls.Add($not)
        $yenile = {
            param($kutu, $liste, $not, $kapali, $m)
            $liste.Items.Clear()
            $yol = $kutu.Text.Trim()
            if (-not $yol -or -not (Test-Path -LiteralPath $yol -PathType Container)) { $not.Text = $m.KlasorYok; return }
            $ad = @(Get-KlasorAddonlari $yol)
            foreach ($a in $ad) { [void]$liste.Items.Add($a.Name, ($kapali -notcontains $a.Name)) }
            $not.Text = "$($ad.Count) $($m.Bulundu)"
        }
        & $yenile $kutu $liste $not $ayar[$d].Kapali $m
        $goz.Tag = @{ Dil = $global:ATDiller[$d]; Kutu = $kutu; Liste = $liste; Not = $not; Yenile = $yenile; M = $m }
        $goz.Add_Click({
            $g = $args[0].Tag
            $fb = New-Object System.Windows.Forms.FolderBrowserDialog; $fb.Description = "$($g.Dil) - $($g.M.KlasorBasligi)"
            if ($g.Kutu.Text -and (Test-Path -LiteralPath $g.Kutu.Text)) { $fb.SelectedPath = $g.Kutu.Text }
            if ($fb.ShowDialog() -eq 'OK') { $g.Kutu.Text = $fb.SelectedPath; & $g.Yenile $g.Kutu $g.Liste $g.Not @() $g.M }
        })
        $kutu.Tag = $goz
        $kutu.Add_Leave({ param($s) $g = $s.Tag.Tag; & $g.Yenile $g.Kutu $g.Liste $g.Not @() $g.M })
        $durum[$d] = @{ Kutu = $kutu; Liste = $liste }
    }
    $tamam = New-Object System.Windows.Forms.Button; $tamam.Text = $m.Kaydet; $tamam.DialogResult = 'OK'; Set-Dugme $tamam $true
    $tamam.Location = New-Object System.Drawing.Point(350, 396); $tamam.Size = New-Object System.Drawing.Size(105, 32); $f.Controls.Add($tamam); $f.AcceptButton = $tamam
    $vazgec = New-Object System.Windows.Forms.Button; $vazgec.Text = $m.Vazgec; $vazgec.DialogResult = 'Cancel'; Set-Dugme $vazgec $false
    $vazgec.Location = New-Object System.Drawing.Point(460, 396); $vazgec.Size = New-Object System.Drawing.Size(105, 32); $f.Controls.Add($vazgec); $f.CancelButton = $vazgec
    if ($f.ShowDialog($sahip) -eq 'OK') {
        foreach ($d in $AddonDiller) {
            $l = $durum[$d].Liste
            $ayar[$d].Klasor = $durum[$d].Kutu.Text.Trim()
            # listede gorunup isareti kalkanlar kapali; liste bossa eski kapali listesi korunur
            if ($l.Items.Count) { $ayar[$d].Kapali = @(for ($i = 0; $i -lt $l.Items.Count; $i++) { if (-not $l.GetItemChecked($i)) { [string]$l.Items[$i] } }) }
        }
        Save-AddonAyar $ayar
        return $true
    }
    $false
}

# Pencereyi canli tutar (Windows "yanit vermiyor" demesin)
function Adim { if ($Arayuz -and -not $Arayuz.IsDisposed) { [System.Windows.Forms.Application]::DoEvents() } }

# "Oyunu baslat"a basilana kadar bekler; dil secimi o sirada serbestce degistirilebilir
function Wait-Secim {
    while (-not $Arayuz.IsDisposed -and -not $Arayuz.Tag) { Adim; Start-Sleep -Milliseconds 30 }
    if ($Arayuz.IsDisposed) { return 'iptal' }
    $secim = $Arayuz.Tag
    if ($secim -ne 'iptal') {
        $v = $global:AllodsUI; $v.Kilit = $true
        $v.Satirlar[4][0] = $global:ATMetin2[$global:ATDil].S5B; $v.Satirlar[4][1] = '…'; $v.Durum = $global:ATMetin2[$global:ATDil].Bekle; $v.Ilerleme = 0.04
        Write-Metin (Join-Path $Cikti 'turkce_harfler.txt') $(if ($v.Harf.Checked) { 'acik' } else { 'kapali' })
        $Arayuz.Invalidate(); $v.DurumKutu.Invalidate()
    }
    $secim
}

# Baslat.ps1'in yazilari: alttaki durum yazisi, ilerleme cubugu ve DURUM paneli bunlardan guncellenir.
# $global kullanilir: & ile cagrilan betiklerde (Paket-Uret.ps1) $script: baska kapsami gosterir.
function Add-Kayit($m) {
    if (-not $Arayuz -or $Arayuz.IsDisposed) { return }
    $v = $global:AllodsUI; if (-not $v) { return }
    $n = $global:ATMetin2[$global:ATDil]; if (-not $n) { $n = $global:ATMetin2['tr'] }
    $v.Durum = [string]$m
    if ($v.Kilit) { $v.Ilerleme = [Math]::Min(0.95, $v.Ilerleme + 0.09) }
    if ($m -match 'Allods Turkce guncel \(surum (\d+)\)' -or $m -match 'Allods Turkce surum (\d+) kuruldu') { $v.Satirlar[0][1] = "$($n.Surum) $($Matches[1])" }
    elseif ($m -match 'Oyunu acacak program: (.+)$') { $v.Satirlar[1][1] = $Matches[1] }
    elseif ($m -match 'Turk surumu (\d+)') { $v.Satirlar[2][1] = "$($n.TrSurum) $($Matches[1])" }
    elseif ($m -match '^Addonlar .+ \((\d+) degisiklik\)') { $v.Satirlar[3][0] = $n.S4K; $v.Satirlar[3][1] = $Matches[1] }
    elseif ($m -match 'baslatiliyor') { $v.Ilerleme = 1.0; $v.Satirlar[4][1] = [string][char]0x2714 }
    if ($m -match '^HATA') { $v.Satirlar[4][1] = [string][char]0x2716; $v.Satirlar[4][2] = [System.Drawing.Color]::FromArgb(240, 110, 90) }
    $Arayuz.Invalidate(); if ($v.DurumKutu) { $v.DurumKutu.Invalidate() }
    Adim
}
