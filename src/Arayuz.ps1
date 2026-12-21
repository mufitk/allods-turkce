# Ana pencere: dil secimi + "Oyunu baslat" dugmesi + addon penceresi. Windows Forms; ek bir sey kurmak gerekmez.
# Pencere yalnizca secim ve bilgi icindir: asil isi Baslat.ps1 yapar, uzun beklemelerde pencereyi Adim ile canli tutar.
# Dil dugmesi yalnizca pencere dilini ve secimi degistirir; oyun "Oyunu baslat" dugmesine basilinca acilir.
Add-Type -AssemblyName System.Windows.Forms, System.Drawing, Microsoft.VisualBasic
[System.Windows.Forms.Application]::EnableVisualStyles()

# Allods temasi: koyu kahve arka plan, altin rengi yazi ve cerceve
$script:Renk = @{
    Zemin = [System.Drawing.Color]::FromArgb(8, 30, 28);  Panel = [System.Drawing.Color]::FromArgb(20, 70, 58)
    Altin = [System.Drawing.Color]::FromArgb(240, 190, 100); Yazi = [System.Drawing.Color]::FromArgb(232, 220, 196)
    Soluk = [System.Drawing.Color]::FromArgb(150, 134, 108); Secili = [System.Drawing.Color]::FromArgb(70, 200, 150)
    Koyu = [System.Drawing.Color]::FromArgb(4, 22, 18)
}
$script:Yazitipi = 'Georgia'

# Pencere dili: arayuz metinleri (Windows'ta bu yazi tipleri Turkce ve Kiril harflerini gosterir)
$script:Metin = @{
    tr = @{ Baslik = 'Oyunu hangi dilde açmak istiyorsun?'; Baslat = 'Oyunu başlat'; Addon = 'Addonlar'; Klasor = 'Klasör'; Gunluk = 'Günlük'; Addonlar = 'Addonlar'; Durum = 'DURUM'; Hosgeldin = 'Allods Trium''a hoş geldin'; Hazir = 'Hazır. Dili seç ve oyunu başlat.'
            Aciklama = 'Metnin yaklaşık %90''ı Türkçe, kalanı İngilizce.'; Kayit = 'Ayrıntılar'
            AdPencere = 'Addonları kur'; AdBilgi = "Her dil için bir klasör göster (örnek: addons-en, addons-tr) ve addonlarını oraya koy.`r`nOyun o dilde açılırken işaretli addonlar kurulur, diğer dillerinkiler kaldırılır."
            Gozat = 'Klasör seç...'; Kaydet = 'Kaydet'; Vazgec = 'Vazgeç'; KlasorYok = 'Klasör yok. Seç ya da oluştur, sonra addonlarını koy.'; Bulundu = 'addon bulundu.'; KlasorBasligi = 'addonlarının klasörü' }
    en = @{ Baslik = 'Which language do you want to play in?'; Baslat = 'Start game'; Addon = 'Addons'; Klasor = 'Folder'; Gunluk = 'Log'; Addonlar = 'Addons'; Durum = 'STATUS'; Hosgeldin = 'Welcome to Allods Trium'; Hazir = 'Ready. Pick a language and start.'
            Aciklama = 'Full English texts (HerasX / Allods-English).'; Kayit = 'Details'
            AdPencere = 'Install addons'; AdBilgi = "Pick a folder for each language (for example addons-en, addons-tr) and put your addons there.`r`nWhen the game starts in that language the checked addons are installed and the other languages' addons are removed."
            Gozat = 'Choose folder...'; Kaydet = 'Save'; Vazgec = 'Cancel'; KlasorYok = 'No such folder. Choose or create it, then put your addons in.'; Bulundu = 'addons found.'; KlasorBasligi = 'addons folder' }
    ru = @{ Baslik = 'На каком языке запустить игру?'; Baslat = 'Запустить'; Addon = 'Аддоны'; Klasor = 'Папка'; Gunluk = 'Журнал'; Addonlar = 'Аддоны'; Durum = 'СОСТОЯНИЕ'; Hosgeldin = 'Добро пожаловать в Allods Trium'; Hazir = 'Готово. Выберите язык и запустите.'
            Aciklama = 'Оригинальный клиент, без изменений.'; Kayit = 'Подробности'
            AdPencere = 'Установка аддонов'; AdBilgi = "Укажите папку для каждого языка (например addons-en, addons-tr) и положите туда аддоны.`r`nПри запуске игры на этом языке отмеченные аддоны ставятся, аддоны других языков убираются."
            Gozat = 'Выбрать папку...'; Kaydet = 'Сохранить'; Vazgec = 'Отмена'; KlasorYok = 'Папки нет. Выберите или создайте её, затем положите аддоны.'; Bulundu = 'аддонов найдено.'; KlasorBasligi = 'папка аддонов' }
}
$script:Diller = [ordered]@{ tr = 'Türkçe'; en = 'English'; ru = 'Русский' }
$script:Dil = 'tr'
$script:UI = @{}

function Set-Dugme($d, $secili) {
    $d.FlatStyle = 'Flat'; $d.FlatAppearance.BorderColor = $script:Renk.Altin; $d.FlatAppearance.BorderSize = 1
    $d.Cursor = [System.Windows.Forms.Cursors]::Hand
    if ($secili) { $d.BackColor = $script:Renk.Secili; $d.ForeColor = $script:Renk.Koyu } else { $d.BackColor = $script:Renk.Panel; $d.ForeColor = $script:Renk.Altin }
}

# veri\gorsel_*.txt: pencere gorselleri (base64). Guncelleyici yalnizca metin dosyasi indirdigi icin resimler boyle saklanir.
function Get-Gorsel($ad) {
    $yol = Join-Path $Kok "veri\gorsel_$ad.txt"
    if (-not (Test-Path -LiteralPath $yol)) { return $null }
    $ms = New-Object System.IO.MemoryStream(, [Convert]::FromBase64String([IO.File]::ReadAllText($yol).Trim()))
    [System.Drawing.Image]::FromStream($ms)
}

# Secili dilin addon listesini sol paneldeki listeye yazar
function Update-AddonListesi($kod) {
    $l = $script:UI.AddonListe; $l.Items.Clear()
    try {
        $ayar = Get-AddonAyar
        if (-not $ayar.Contains($kod)) { return }
        $yol = $ayar[$kod].Klasor
        if (-not $yol -or -not (Test-Path -LiteralPath $yol -PathType Container)) { [void]$l.Items.Add('-'); return }
        $ad = @(Get-KlasorAddonlari $yol | Where-Object { $ayar[$kod].Kapali -notcontains $_.Name })
        if (-not $ad.Count) { [void]$l.Items.Add('-') }
        foreach ($a in $ad) { [void]$l.Items.Add($a.Name) }
    } catch { Yaz-Gunluk "addon listesi: $($_.Exception.Message)" }
}

# Pencere dilini degistirir: tum yazilar secilen dile gecer, secili dil dugmesi vurgulanir
function Set-PencereDili($kod) {
    $script:Dil = $kod; $m = $script:Metin[$kod]; $u = $script:UI
    $u.Baslat.Text = $m.Baslat; $u.Addon.Text = $m.Addon; $u.Klasor.Text = $m.Klasor; $u.Gunluk.Text = $m.Gunluk
    $u.AddonBaslik.Text = "$($m.Addonlar) · $($script:Diller[$kod])"; $u.DurumBaslik.Text = $m.Durum
    $u.Hosgeldin.Text = $m.Hosgeldin; $u.Secili.Text = $m.Aciklama; $u.Durum.Text = $m.Hazir
    foreach ($k in $script:Diller.Keys) { Set-Dugme $u.Diller[$k] ($k -eq $kod) }
    Update-AddonListesi $kod
    $u.Form.Tag = ''
}

function New-Etiket($x, $y, $w, $h, $boyut, $renk, $kalin) {
    $l = New-Object System.Windows.Forms.Label
    $l.AutoSize = $false; $l.BackColor = [System.Drawing.Color]::Transparent; $l.ForeColor = $renk
    $l.Location = New-Object System.Drawing.Point($x, $y); $l.Size = New-Object System.Drawing.Size($w, $h)
    $stil = if ($kalin) { [System.Drawing.FontStyle]::Bold } else { [System.Drawing.FontStyle]::Regular }
    $l.Font = New-Object System.Drawing.Font($script:Yazitipi, $boyut, $stil); $l
}

# Pencereyi kurar ve gosterir. Donus: pencere nesnesi. "Oyunu baslat"a basinca $Arayuz.Tag secilen dil (tr / en / ru) olur, kapatilirsa 'iptal'.
# Yerlesim: ustte ALLODS / TRIUM LAUNCHER logosu ve araclar, ortada afis, altta addon ve durum panelleri, solda dil, sagda yuvarlak baslat dugmesi.
function Show-Arayuz($surum, $onceki) {
    $r = $script:Renk
    $f = New-Object System.Windows.Forms.Form
    $f.Text = "Allods Trium Launcher - $surum"; $f.StartPosition = 'CenterScreen'; $f.FormBorderStyle = 'FixedSingle'
    $f.MaximizeBox = $false; $f.ClientSize = New-Object System.Drawing.Size(760, 600); $f.Font = New-Object System.Drawing.Font('Segoe UI', 10)
    $f.BackColor = $r.Zemin; $f.ForeColor = $r.Yazi; $f.Tag = ''
    $zemin = Get-Gorsel 'zemin'; if ($zemin) { $f.BackgroundImage = $zemin; $f.BackgroundImageLayout = 'None' }
    $tip = $f.GetType().GetProperty('DoubleBuffered', [Reflection.BindingFlags]'Instance,NonPublic'); $tip.SetValue($f, $true, $null)
    $u = $script:UI = @{ Form = $f; Diller = @{} }

    # Hareketli logo (GIF; PictureBox kendisi oynatir)
    $logo = New-Object System.Windows.Forms.PictureBox
    $logo.Location = New-Object System.Drawing.Point(32, 22); $logo.Size = New-Object System.Drawing.Size(272, 69); $logo.BackColor = [System.Drawing.Color]::Transparent
    $g = Get-Gorsel 'logo'; if ($g) { $logo.Image = $g } else { $logo.Visible = $false }
    $f.Controls.Add($logo)

    # Ust araclar
    $x = 470
    foreach ($ad in 'Addon', 'Klasor', 'Gunluk') {
        $d = New-Object System.Windows.Forms.Button
        $d.Location = New-Object System.Drawing.Point($x, 40); $d.Size = New-Object System.Drawing.Size(84, 44); $d.Font = New-Object System.Drawing.Font('Segoe UI', 9, [System.Drawing.FontStyle]::Bold)
        Set-Dugme $d $false; $f.Controls.Add($d); $u[$ad] = $d; $x += 90
    }
    $u.Addon.Add_Click({ try { if (Show-AddonPenceresi $script:UI.Form) { Update-AddonListesi $script:Dil } } catch { Yaz-Gunluk "addon penceresi: $($_.Exception.Message)"; [void][System.Windows.Forms.MessageBox]::Show($script:UI.Form, $_.Exception.Message, 'Allods Trium') } })
    $u.Klasor.Add_Click({ try { Start-Process explorer.exe -ArgumentList "`"$Kok`"" } catch {} })
    $u.Gunluk.Add_Click({ try { if (Test-Path -LiteralPath $Gunluk) { Start-Process notepad.exe -ArgumentList "`"$Gunluk`"" } } catch {} })

    # Afis: launcher klasorunde afis.png / afis.jpg varsa o (yavasca kayar; alt kisim gosterilmez), yoksa hareketli adalar
    $afis = New-Object System.Windows.Forms.PictureBox
    $afis.Location = New-Object System.Drawing.Point(33, 109); $afis.Size = New-Object System.Drawing.Size(700, 190); $afis.BackColor = $r.Koyu
    $yerel = @('afis.png', 'afis.jpg', 'resim.png') | ForEach-Object { Join-Path $Kok $_ } | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    if ($yerel) {
        try {
            $ham = [System.Drawing.Image]::FromFile($yerel)
            $gen = 780; $yuk = [int]($ham.Height * $gen / $ham.Width)
            $script:AfisResim = New-Object System.Drawing.Bitmap($ham, $gen, $yuk); $ham.Dispose()
            # resmin ust %55'i icinde gezinir: alttaki logo gorunmez
            # resim.png (Allods logolu resim) icin yalnizca ust %55 gezilir: alttaki logo gorunmez
            $sinir = if ($yerel -like '*resim.png') { [int]($yuk * 0.55) } else { $yuk }
            $script:AfisMaxY = [Math]::Max(0, [Math]::Min($yuk - 190, $sinir - 190)); $script:AfisAdim = 0.0
            $rs = New-Object Random; $script:Kivilcim = @(1..28 | ForEach-Object { @{ X = $rs.Next(0, 700); Y = $rs.Next(0, 190); H = 0.3 + $rs.NextDouble(); B = 2 + $rs.Next(0, 3) } })
            $afis.Add_Paint({ param($s, $e)
                $t = $script:AfisAdim; $ox = [int](40 + 40 * [Math]::Sin($t)); $oy = [int]($script:AfisMaxY / 2 * (1 - [Math]::Cos($t * 0.7)))
                $e.Graphics.DrawImage($script:AfisResim, (New-Object System.Drawing.Rectangle(0, 0, 700, 190)), (New-Object System.Drawing.Rectangle($ox, $oy, 700, 190)), [System.Drawing.GraphicsUnit]::Pixel)
                # yukselen kivilcimlar
                $e.Graphics.SmoothingMode = 'AntiAlias'
                foreach ($k in $script:Kivilcim) {
                    $k.Y -= $k.H; if ($k.Y -lt -4) { $k.Y = 194; $k.X = ($k.X * 7 + 131) % 700 }
                    $a = [int](120 + 100 * [Math]::Sin($t * 20 + $k.X))
                    $fr = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb([Math]::Max(20, $a), 170, 255, 200))
                    $e.Graphics.FillEllipse($fr, [float]($k.X + 6 * [Math]::Sin($k.Y / 20)), [float]$k.Y, $k.B, $k.B); $fr.Dispose()
                } })
            $u.AfisSaat = New-Object System.Windows.Forms.Timer; $u.AfisSaat.Interval = 50
            $u.AfisSaat.Add_Tick({ $script:AfisAdim += 0.003; $script:UI.Afis.Invalidate() }); $u.AfisSaat.Start()
        } catch { Yaz-Gunluk "afis: $($_.Exception.Message)"; $yerel = $null }
    }
    if (-not $yerel) { $g = Get-Gorsel 'afis'; if ($g) { $afis.Image = $g } }
    $u.Afis = $afis
    $u.Hosgeldin = New-Etiket 330 12 360 40 17 $r.Altin $true; $u.Hosgeldin.TextAlign = 'MiddleRight'
    $u.Secili = New-Etiket 12 150 440 26 9 $r.Yazi $false; $u.Secili.BackColor = [System.Drawing.Color]::FromArgb(170, 4, 20, 16); $u.Secili.TextAlign = 'MiddleLeft'
    $afis.Controls.Add($u.Hosgeldin); $afis.Controls.Add($u.Secili)
    $f.Controls.Add($afis)

    # Addon paneli
    $u.AddonBaslik = New-Etiket 40 314 236 22 10 $r.Altin $true
    $u.AddonListe = New-Object System.Windows.Forms.ListBox
    $u.AddonListe.Location = New-Object System.Drawing.Point(36, 344); $u.AddonListe.Size = New-Object System.Drawing.Size(242, 100)
    $u.AddonListe.BorderStyle = 'None'; $u.AddonListe.BackColor = [System.Drawing.Color]::FromArgb(6, 22, 20); $u.AddonListe.ForeColor = $r.Yazi; $u.AddonListe.SelectionMode = 'None'
    # Durum paneli (ayrintilar)
    $u.DurumBaslik = New-Etiket 304 314 420 22 10 $r.Altin $true
    $u.Kayit = New-Object System.Windows.Forms.TextBox
    $u.Kayit.Multiline = $true; $u.Kayit.ReadOnly = $true; $u.Kayit.ScrollBars = 'Vertical'; $u.Kayit.BorderStyle = 'None'
    $u.Kayit.BackColor = [System.Drawing.Color]::FromArgb(6, 22, 20); $u.Kayit.ForeColor = $r.Yazi
    $u.Kayit.Location = New-Object System.Drawing.Point(300, 344); $u.Kayit.Size = New-Object System.Drawing.Size(428, 100); $u.Kayit.Font = New-Object System.Drawing.Font('Consolas', 9); $u.Kayit.Name = 'kayit'
    $f.Controls.AddRange(@($u.AddonBaslik, $u.AddonListe, $u.DurumBaslik, $u.Kayit))

    # Dil dugmeleri (sol alt)
    $y = 468
    foreach ($kod in $script:Diller.Keys) {
        $d = New-Object System.Windows.Forms.Button
        $d.Text = $script:Diller[$kod]; $d.Tag = $kod; $d.Size = New-Object System.Drawing.Size(124, 32); $d.Location = New-Object System.Drawing.Point(32, $y)
        $d.Font = New-Object System.Drawing.Font($script:Yazitipi, 11, [System.Drawing.FontStyle]::Bold)
        $d.Add_Click({ param($s) try { Set-PencereDili $s.Tag } catch { Yaz-Gunluk "dil dugmesi: $($_.Exception.Message)" } })
        $f.Controls.Add($d); $u.Diller[$kod] = $d; $y += 38
    }

    # Durum yazisi ve ilerleme cubugu
    $u.Durum = New-Etiket 180 490 400 20 9 $r.Yazi $false; $u.Durum.Name = 'durum'
    $u.Cubuk = New-Object System.Windows.Forms.ProgressBar
    $u.Cubuk.Location = New-Object System.Drawing.Point(180, 516); $u.Cubuk.Size = New-Object System.Drawing.Size(400, 22); $u.Cubuk.Name = 'cubuk'
    $f.Controls.AddRange(@($u.Durum, $u.Cubuk))

    # Yuvarlak "Oyunu baslat"
    $u.Baslat = New-Object System.Windows.Forms.Button
    $u.Baslat.Size = New-Object System.Drawing.Size(122, 122); $u.Baslat.Location = New-Object System.Drawing.Point(604, 462)
    $u.Baslat.Font = New-Object System.Drawing.Font($script:Yazitipi, 12, [System.Drawing.FontStyle]::Bold)
    $yol = New-Object System.Drawing.Drawing2D.GraphicsPath; $yol.AddEllipse(0, 0, 122, 122); $u.Baslat.Region = New-Object System.Drawing.Region($yol)
    Set-Dugme $u.Baslat $true; $u.Baslat.FlatAppearance.BorderSize = 0
    $u.Baslat.Add_Click({ try { $script:UI.Form.Tag = $script:Dil } catch { Yaz-Gunluk "baslat dugmesi: $($_.Exception.Message)" } })
    $f.Controls.Add($u.Baslat); $f.AcceptButton = $u.Baslat
    # baslat dugmesi hafifce parlar
    $u.Saat = New-Object System.Windows.Forms.Timer; $u.Saat.Interval = 60; $script:Parilti = 0.0
    $u.Saat.Add_Tick({ $script:Parilti += 0.08; $k = [int](30 * (1 + [Math]::Sin($script:Parilti)))
        $script:UI.Baslat.BackColor = [System.Drawing.Color]::FromArgb(40 + $k, [Math]::Min(255, 180 + $k), 130 + $k) })
    $u.Saat.Start()

    $alt = New-Etiket 10 586 740 14 7 $r.Soluk $false; $alt.Font = New-Object System.Drawing.Font('Segoe UI', 7); $alt.TextAlign = 'MiddleCenter'
    $alt.Text = "Allods Trium Launcher · ATL $surum"; $f.Controls.Add($alt)

    if ($onceki -notin $script:Diller.Keys) { $onceki = 'tr' }
    Set-PencereDili $onceki
    $f.Add_FormClosing({ param($s, $e) if (-not $s.Tag) { $s.Tag = 'iptal' }; foreach ($t in $script:UI.Saat, $script:UI.AfisSaat) { if ($t) { $t.Stop() } } })
    $f.Show(); $f.Activate()
    $f
}

# "Addonlari kur" penceresi: her dil icin klasor secilir, klasordeki addonlar listelenir, kurulacaklar isaretlenir.
# Ayar cikti\addon_ayar.json'a yazilir; addonlar oyun acilirken (Baslat.ps1 -> Set-Addonlar) kurulur. Pencere dili ana pencerenin dilidir.
function Show-AddonPenceresi($sahip) {
    $r = $script:Renk; $m = $script:Metin[$script:Dil]
    $ayar = Get-AddonAyar
    $f = New-Object System.Windows.Forms.Form
    $f.Text = $m.AdPencere; $f.StartPosition = 'CenterParent'; $f.FormBorderStyle = 'FixedDialog'; $f.MaximizeBox = $false; $f.MinimizeBox = $false
    $f.ClientSize = New-Object System.Drawing.Size(580, 440); $f.Font = New-Object System.Drawing.Font('Segoe UI', 10); $f.BackColor = $r.Zemin; $f.ForeColor = $r.Yazi
    $bilgi = New-Object System.Windows.Forms.Label
    $bilgi.Text = $m.AdBilgi; $bilgi.Location = New-Object System.Drawing.Point(15, 10); $bilgi.Size = New-Object System.Drawing.Size(550, 48); $f.Controls.Add($bilgi)
    $sekmeler = New-Object System.Windows.Forms.TabControl
    $sekmeler.Location = New-Object System.Drawing.Point(15, 62); $sekmeler.Size = New-Object System.Drawing.Size(550, 320); $f.Controls.Add($sekmeler)
    $durum = @{}
    foreach ($d in $AddonDiller) {
        $t = New-Object System.Windows.Forms.TabPage; $t.Text = $script:Diller[$d]; $t.BackColor = $r.Panel; $t.ForeColor = $r.Yazi; [void]$sekmeler.TabPages.Add($t)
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
        $goz.Tag = @{ Dil = $script:Diller[$d]; Kutu = $kutu; Liste = $liste; Not = $not; Yenile = $yenile; M = $m }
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

# "Oyunu baslat"a basilana kadar bekler; dil dugmeleri o sirada serbestce degistirilebilir
function Wait-Secim {
    while (-not $Arayuz.IsDisposed -and -not $Arayuz.Tag) { Adim; Start-Sleep -Milliseconds 30 }
    if ($Arayuz.IsDisposed) { return 'iptal' }
    $secim = $Arayuz.Tag
    if ($secim -ne 'iptal') {
        foreach ($c in $Arayuz.Controls) { if ($c -is [System.Windows.Forms.Button]) { $c.Enabled = $false } }
        $c = $Arayuz.Controls['cubuk']; if ($c) { $c.Style = 'Marquee' }
    }
    $secim
}

function Add-Kayit($m) {
    if (-not $Arayuz -or $Arayuz.IsDisposed) { return }
    # Paket-Uret.ps1 gibi & ile cagrilan betiklerde $script:UI gorunmez; kutu pencereden adiyla bulunur
    $k = $Arayuz.Controls['kayit']; if ($k) { $k.AppendText("- $m`r`n") }
    $d = $Arayuz.Controls['durum']; if ($d) { $d.Text = "$m" }; Adim
}
