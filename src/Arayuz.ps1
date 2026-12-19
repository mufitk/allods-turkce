# Dil secim penceresi ve ilerleme yazilari. Windows Forms; ek bir sey kurmak gerekmez.
# Pencere yalnizca secim ve bilgi icindir: asil isi Baslat.ps1 yapar, uzun beklemelerde pencereyi Adim ile canli tutar.
Add-Type -AssemblyName System.Windows.Forms, System.Drawing, Microsoft.VisualBasic
[System.Windows.Forms.Application]::EnableVisualStyles()

$Diller = [ordered]@{
    tr = @{ Dugme = 'Türkçe';  Aciklama = 'Metnin yaklaşık %90''ı Türkçe, kalanı İngilizce.' }
    en = @{ Dugme = 'English'; Aciklama = 'Full English texts (HerasX / Allods-English).' }
    ru = @{ Dugme = 'Русский'; Aciklama = 'Оригинальный клиент, без изменений.' }
}

# Pencereyi kurar ve gosterir. Donus: pencere nesnesi. Secim $Arayuz.Tag'e yazilir (tr / en / ru), kapatilirsa 'iptal'.
function Show-Arayuz($surum, $onceki) {
    $f = New-Object System.Windows.Forms.Form
    $f.Text = "Allods Online - surum $surum"; $f.StartPosition = 'CenterScreen'; $f.FormBorderStyle = 'FixedDialog'
    $f.MaximizeBox = $false; $f.ClientSize = New-Object System.Drawing.Size(520, 400); $f.Font = New-Object System.Drawing.Font('Segoe UI', 10)
    $f.Tag = ''
    $baslik = New-Object System.Windows.Forms.Label
    $baslik.Text = 'Oyunu hangi dilde açmak istiyorsun?'; $baslik.AutoSize = $true; $baslik.Location = New-Object System.Drawing.Point(20, 18)
    $baslik.Font = New-Object System.Drawing.Font('Segoe UI', 12, [System.Drawing.FontStyle]::Bold)
    $f.Controls.Add($baslik)
    $aciklama = New-Object System.Windows.Forms.Label
    $aciklama.AutoSize = $false; $aciklama.Size = New-Object System.Drawing.Size(480, 22); $aciklama.Location = New-Object System.Drawing.Point(20, 112)
    $f.Controls.Add($aciklama)
    $x = 20
    foreach ($kod in $Diller.Keys) {
        $d = New-Object System.Windows.Forms.Button
        $d.Text = $Diller[$kod].Dugme; $d.Tag = $kod; $d.Size = New-Object System.Drawing.Size(150, 50); $d.Location = New-Object System.Drawing.Point($x, 55)
        $d.Font = New-Object System.Drawing.Font('Segoe UI', 12)
        $d.Add_Click({ param($s) $s.FindForm().Tag = $s.Tag })
        $d.Add_MouseEnter({ param($s) $aciklama.Text = $Diller[$s.Tag].Aciklama }.GetNewClosure())
        if ($kod -eq $onceki) { $f.AcceptButton = $d; $d.Font = New-Object System.Drawing.Font('Segoe UI', 12, [System.Drawing.FontStyle]::Bold); $aciklama.Text = $Diller[$kod].Aciklama }
        $f.Controls.Add($d); $x += 165
    }
    $ad = New-Object System.Windows.Forms.Button
    $ad.Text = 'Addonları kur...'; $ad.Size = New-Object System.Drawing.Size(150, 28); $ad.Location = New-Object System.Drawing.Point(350, 133)
    $ad.Add_Click({ param($s) [void](Show-AddonPenceresi $s.FindForm()) })
    $f.Controls.Add($ad)
    $harf = New-Object System.Windows.Forms.CheckBox
    $harf.Text = 'Türkçe harfleri olduğu gibi göster (ğ ş İ)'; $harf.AutoSize = $true; $harf.Name = 'harf'
    $harf.Location = New-Object System.Drawing.Point(20, 137)
    $harfAyar = Join-Path $Cikti 'turkce_harfler.txt'
    $harf.Checked = (Test-Path -LiteralPath $harfAyar) -and (Read-Metin $harfAyar) -eq 'acik'
    $f.Controls.Add($harf)
    $kayit = New-Object System.Windows.Forms.TextBox
    $kayit.Multiline = $true; $kayit.ReadOnly = $true; $kayit.ScrollBars = 'Vertical'; $kayit.BackColor = [System.Drawing.Color]::White
    $kayit.Location = New-Object System.Drawing.Point(20, 168); $kayit.Size = New-Object System.Drawing.Size(480, 212); $kayit.Font = New-Object System.Drawing.Font('Consolas', 9)
    $kayit.Name = 'kayit'
    $f.Controls.Add($kayit)
    $f.Add_FormClosing({ param($s, $e) if (-not $s.Tag) { $s.Tag = 'iptal' } })
    $f.Show(); $f.Activate()
    $f
}

# "Addonlari kur" penceresi: her dil icin klasor secilir, klasordeki addonlar listelenir, kurulacaklar isaretlenir.
# Ayar cikti\addon_ayar.json'a yazilir; addonlar oyun acilirken (Baslat.ps1 -> Set-Addonlar) kurulur.
function Show-AddonPenceresi($sahip) {
    $ayar = Get-AddonAyar
    $f = New-Object System.Windows.Forms.Form
    $f.Text = 'Addonlari kur'; $f.StartPosition = 'CenterParent'; $f.FormBorderStyle = 'FixedDialog'; $f.MaximizeBox = $false; $f.MinimizeBox = $false
    $f.ClientSize = New-Object System.Drawing.Size(560, 430); $f.Font = New-Object System.Drawing.Font('Segoe UI', 10)
    $bilgi = New-Object System.Windows.Forms.Label
    $bilgi.Text = "Her dil icin bir klasor goster (ornek: addons-en, addons-tr) ve addonlarini oraya koy.`r`nOyun o dilde acilirken isaretli addonlar kurulur, diger dilinkiler kaldirilir."
    $bilgi.Location = New-Object System.Drawing.Point(15, 10); $bilgi.Size = New-Object System.Drawing.Size(530, 44); $f.Controls.Add($bilgi)
    $sekmeler = New-Object System.Windows.Forms.TabControl
    $sekmeler.Location = New-Object System.Drawing.Point(15, 58); $sekmeler.Size = New-Object System.Drawing.Size(530, 320); $f.Controls.Add($sekmeler)
    $ad = @{ tr = 'Türkçe'; en = 'English'; ru = 'Русский' }
    $durum = @{}
    foreach ($d in $AddonDiller) {
        $t = New-Object System.Windows.Forms.TabPage; $t.Text = $ad[$d]; $sekmeler.TabPages.Add($t)
        $kutu = New-Object System.Windows.Forms.TextBox; $kutu.Location = New-Object System.Drawing.Point(8, 10); $kutu.Size = New-Object System.Drawing.Size(400, 26)
        $kutu.Text = $ayar[$d].Klasor; $t.Controls.Add($kutu)
        $goz = New-Object System.Windows.Forms.Button; $goz.Text = 'Klasor sec...'; $goz.Location = New-Object System.Drawing.Point(414, 8); $goz.Size = New-Object System.Drawing.Size(98, 28); $t.Controls.Add($goz)
        $liste = New-Object System.Windows.Forms.CheckedListBox; $liste.CheckOnClick = $true
        $liste.Location = New-Object System.Drawing.Point(8, 44); $liste.Size = New-Object System.Drawing.Size(504, 230); $t.Controls.Add($liste)
        $not = New-Object System.Windows.Forms.Label; $not.AutoSize = $false; $not.Location = New-Object System.Drawing.Point(8, 278); $not.Size = New-Object System.Drawing.Size(504, 20)
        $not.ForeColor = [System.Drawing.Color]::DimGray; $t.Controls.Add($not)
        $yenile = {
            param($kutu, $liste, $not, $kapali)
            $liste.Items.Clear()
            $yol = $kutu.Text.Trim()
            if (-not $yol -or -not (Test-Path -LiteralPath $yol -PathType Container)) { $not.Text = 'Klasor yok. Sec ya da olustur, sonra addonlarini koy.'; return }
            $ad = @(Get-KlasorAddonlari $yol)
            foreach ($a in $ad) { [void]$liste.Items.Add($a.Name, ($kapali -notcontains $a.Name)) }
            $not.Text = "$($ad.Count) addon bulundu."
        }
        & $yenile $kutu $liste $not $ayar[$d].Kapali
        $goz.Add_Click({
            $fb = New-Object System.Windows.Forms.FolderBrowserDialog; $fb.Description = "$($args[0].Tag.Dil) addonlarinin klasoru"
            if ($args[0].Tag.Kutu.Text -and (Test-Path -LiteralPath $args[0].Tag.Kutu.Text)) { $fb.SelectedPath = $args[0].Tag.Kutu.Text }
            if ($fb.ShowDialog() -eq 'OK') { $args[0].Tag.Kutu.Text = $fb.SelectedPath; & $args[0].Tag.Yenile $args[0].Tag.Kutu $args[0].Tag.Liste $args[0].Tag.Not @() }
        })
        $goz.Tag = @{ Dil = $ad[$d]; Kutu = $kutu; Liste = $liste; Not = $not; Yenile = $yenile }
        $kutu.Add_Leave({ param($s) $g = $s.Parent.Controls | Where-Object { $_ -is [System.Windows.Forms.Button] } | Select-Object -First 1; & $g.Tag.Yenile $g.Tag.Kutu $g.Tag.Liste $g.Tag.Not @() })
        $durum[$d] = @{ Kutu = $kutu; Liste = $liste }
    }
    $tamam = New-Object System.Windows.Forms.Button; $tamam.Text = 'Kaydet'; $tamam.DialogResult = 'OK'
    $tamam.Location = New-Object System.Drawing.Point(340, 388); $tamam.Size = New-Object System.Drawing.Size(100, 32); $f.Controls.Add($tamam); $f.AcceptButton = $tamam
    $vazgec = New-Object System.Windows.Forms.Button; $vazgec.Text = 'Vazgec'; $vazgec.DialogResult = 'Cancel'
    $vazgec.Location = New-Object System.Drawing.Point(446, 388); $vazgec.Size = New-Object System.Drawing.Size(100, 32); $f.Controls.Add($vazgec); $f.CancelButton = $vazgec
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

# Secim yapilana kadar bekler
function Wait-Secim {
    while (-not $Arayuz.IsDisposed -and -not $Arayuz.Tag) { Adim; Start-Sleep -Milliseconds 30 }
    if ($Arayuz.IsDisposed) { return 'iptal' }
    foreach ($c in $Arayuz.Controls) { if ($c -is [System.Windows.Forms.Button]) { $c.Enabled = $false } }
    Write-Metin (Join-Path $Cikti 'turkce_harfler.txt') $(if ($Arayuz.Controls['harf'].Checked) { 'acik' } else { 'kapali' })
    $Arayuz.Tag
}

function Add-Kayit($m) {
    if (-not $Arayuz -or $Arayuz.IsDisposed) { return }
    $k = $Arayuz.Controls['kayit']; $k.AppendText("- $m`r`n"); Adim
}
