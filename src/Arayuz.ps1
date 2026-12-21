# Ana pencere: dil secimi + "Oyunu baslat" dugmesi + addon penceresi. Windows Forms; ek bir sey kurmak gerekmez.
# Pencere yalnizca secim ve bilgi icindir: asil isi Baslat.ps1 yapar, uzun beklemelerde pencereyi Adim ile canli tutar.
# Dil dugmesi yalnizca pencere dilini ve secimi degistirir; oyun "Oyunu baslat" dugmesine basilinca acilir.
Add-Type -AssemblyName System.Windows.Forms, System.Drawing, Microsoft.VisualBasic
[System.Windows.Forms.Application]::EnableVisualStyles()

# Allods temasi: koyu kahve arka plan, altin rengi yazi ve cerceve
$script:Renk = @{
    Zemin = [System.Drawing.Color]::FromArgb(27, 21, 15);  Panel = [System.Drawing.Color]::FromArgb(43, 33, 22)
    Altin = [System.Drawing.Color]::FromArgb(224, 183, 98); Yazi = [System.Drawing.Color]::FromArgb(232, 220, 196)
    Soluk = [System.Drawing.Color]::FromArgb(150, 134, 108); Secili = [System.Drawing.Color]::FromArgb(196, 146, 52)
    Koyu = [System.Drawing.Color]::FromArgb(30, 22, 12)
}
$script:Yazitipi = 'Georgia'

# Pencere dili: arayuz metinleri (Windows'ta bu yazi tipleri Turkce ve Kiril harflerini gosterir)
$script:Metin = @{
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
$script:Diller = [ordered]@{ tr = 'Türkçe'; en = 'English'; ru = 'Русский' }
$script:Dil = 'tr'
$script:UI = @{}

function Set-Dugme($d, $secili) {
    $d.FlatStyle = 'Flat'; $d.FlatAppearance.BorderColor = $script:Renk.Altin; $d.FlatAppearance.BorderSize = 1
    $d.Cursor = [System.Windows.Forms.Cursors]::Hand
    if ($secili) { $d.BackColor = $script:Renk.Secili; $d.ForeColor = $script:Renk.Koyu } else { $d.BackColor = $script:Renk.Panel; $d.ForeColor = $script:Renk.Altin }
}

# Pencere dilini degistirir: tum yazilar secilen dile gecer, secili dil dugmesi vurgulanir
function Set-PencereDili($kod) {
    $script:Dil = $kod; $m = $script:Metin[$kod]; $u = $script:UI
    $u.Baslik.Text = $m.Baslik; $u.Baslat.Text = $m.Baslat; $u.Addon.Text = $m.Addon; $u.Harf.Text = $m.Harf; $u.Aciklama.Text = $m.Aciklama
    foreach ($k in $script:Diller.Keys) { Set-Dugme $u.Diller[$k] ($k -eq $kod) }
    $u.Form.Tag = ''
}

# Pencereyi kurar ve gosterir. Donus: pencere nesnesi. "Oyunu baslat"a basinca $Arayuz.Tag secilen dil (tr / en / ru) olur, kapatilirsa 'iptal'.
function Show-Arayuz($surum, $onceki) {
    $r = $script:Renk
    $f = New-Object System.Windows.Forms.Form
    $f.Text = "Allods Online - $surum"; $f.StartPosition = 'CenterScreen'; $f.FormBorderStyle = 'FixedDialog'
    $f.MaximizeBox = $false; $f.ClientSize = New-Object System.Drawing.Size(540, 470); $f.Font = New-Object System.Drawing.Font('Segoe UI', 10)
    $f.BackColor = $r.Zemin; $f.ForeColor = $r.Yazi; $f.Tag = ''
    $u = $script:UI = @{ Form = $f; Diller = @{} }

    $u.Baslik = New-Object System.Windows.Forms.Label
    $u.Baslik.AutoSize = $false; $u.Baslik.TextAlign = 'MiddleCenter'; $u.Baslik.Size = New-Object System.Drawing.Size(500, 40); $u.Baslik.Location = New-Object System.Drawing.Point(20, 14)
    $u.Baslik.Font = New-Object System.Drawing.Font($script:Yazitipi, 15, [System.Drawing.FontStyle]::Bold); $u.Baslik.ForeColor = $r.Altin
    $f.Controls.Add($u.Baslik)

    $x = 20
    foreach ($kod in $script:Diller.Keys) {
        $d = New-Object System.Windows.Forms.Button
        $d.Text = $script:Diller[$kod]; $d.Tag = $kod; $d.Size = New-Object System.Drawing.Size(160, 48); $d.Location = New-Object System.Drawing.Point($x, 62)
        $d.Font = New-Object System.Drawing.Font($script:Yazitipi, 13, [System.Drawing.FontStyle]::Bold)
        $d.Add_Click({ param($s) try { Set-PencereDili $s.Tag } catch { Yaz-Gunluk "dil dugmesi: $($_.Exception.Message)" } })
        $f.Controls.Add($d); $u.Diller[$kod] = $d; $x += 170
    }

    $u.Aciklama = New-Object System.Windows.Forms.Label
    $u.Aciklama.AutoSize = $false; $u.Aciklama.TextAlign = 'MiddleCenter'; $u.Aciklama.Size = New-Object System.Drawing.Size(500, 24); $u.Aciklama.Location = New-Object System.Drawing.Point(20, 118)
    $u.Aciklama.ForeColor = $r.Soluk; $f.Controls.Add($u.Aciklama)

    $u.Harf = New-Object System.Windows.Forms.CheckBox
    $u.Harf.AutoSize = $true; $u.Harf.Location = New-Object System.Drawing.Point(24, 152); $u.Harf.ForeColor = $r.Yazi
    $harfAyar = Join-Path $Cikti 'turkce_harfler.txt'
    $u.Harf.Checked = (Test-Path -LiteralPath $harfAyar) -and (Read-Metin $harfAyar) -eq 'acik'
    $f.Controls.Add($u.Harf)

    $u.Addon = New-Object System.Windows.Forms.Button
    $u.Addon.Size = New-Object System.Drawing.Size(160, 30); $u.Addon.Location = New-Object System.Drawing.Point(360, 148)
    $u.Addon.Add_Click({ try { [void](Show-AddonPenceresi $script:UI.Form) } catch { Yaz-Gunluk "addon penceresi: $($_.Exception.Message)"; [void][System.Windows.Forms.MessageBox]::Show($script:UI.Form, $_.Exception.Message, 'Allods') } })
    $f.Controls.Add($u.Addon)

    $u.Baslat = New-Object System.Windows.Forms.Button
    $u.Baslat.Size = New-Object System.Drawing.Size(500, 52); $u.Baslat.Location = New-Object System.Drawing.Point(20, 190)
    $u.Baslat.Font = New-Object System.Drawing.Font($script:Yazitipi, 15, [System.Drawing.FontStyle]::Bold)
    $u.Baslat.Add_Click({ try { $script:UI.Form.Tag = $script:Dil } catch { Yaz-Gunluk "baslat dugmesi: $($_.Exception.Message)" } })
    $f.Controls.Add($u.Baslat); $f.AcceptButton = $u.Baslat

    $u.Kayit = New-Object System.Windows.Forms.TextBox
    $u.Kayit.Multiline = $true; $u.Kayit.ReadOnly = $true; $u.Kayit.ScrollBars = 'Vertical'; $u.Kayit.BackColor = $r.Panel; $u.Kayit.ForeColor = $r.Yazi; $u.Kayit.BorderStyle = 'FixedSingle'
    $u.Kayit.Location = New-Object System.Drawing.Point(20, 256); $u.Kayit.Size = New-Object System.Drawing.Size(500, 194); $u.Kayit.Font = New-Object System.Drawing.Font('Consolas', 9); $u.Kayit.Name = 'kayit'
    $f.Controls.Add($u.Kayit)

    if ($onceki -notin $script:Diller.Keys) { $onceki = 'tr' }
    Set-PencereDili $onceki; Set-Dugme $u.Addon $false; Set-Dugme $u.Baslat $true
    $f.Add_FormClosing({ param($s, $e) if (-not $s.Tag) { $s.Tag = 'iptal' } })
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
        $script:UI.Harf.Enabled = $false
        Write-Metin (Join-Path $Cikti 'turkce_harfler.txt') $(if ($script:UI.Harf.Checked) { 'acik' } else { 'kapali' })
    }
    $secim
}

function Add-Kayit($m) {
    if (-not $Arayuz -or $Arayuz.IsDisposed) { return }
    # Paket-Uret.ps1 gibi & ile cagrilan betiklerde $script:UI gorunmez; kutu pencereden adiyla bulunur
    $k = $Arayuz.Controls['kayit']; if ($k) { $k.AppendText("- $m`r`n") }; Adim
}
