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

# Pencereyi canli tutar (Windows "yanit vermiyor" demesin)
function Adim { if ($Arayuz -and -not $Arayuz.IsDisposed) { [System.Windows.Forms.Application]::DoEvents() } }

# Secim yapilana kadar bekler
function Wait-Secim {
    while (-not $Arayuz.IsDisposed -and -not $Arayuz.Tag) { Adim; Start-Sleep -Milliseconds 30 }
    if ($Arayuz.IsDisposed) { return 'iptal' }
    foreach ($c in $Arayuz.Controls) { if ($c -is [System.Windows.Forms.ButtonBase]) { $c.Enabled = $false } }
    Write-Metin (Join-Path $Cikti 'turkce_harfler.txt') $(if ($Arayuz.Controls['harf'].Checked) { 'acik' } else { 'kapali' })
    $Arayuz.Tag
}

function Add-Kayit($m) {
    if (-not $Arayuz -or $Arayuz.IsDisposed) { return }
    $k = $Arayuz.Controls['kayit']; $k.AppendText("- $m`r`n"); Adim
}
