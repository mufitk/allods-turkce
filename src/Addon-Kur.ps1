# Kurulu addonlarin arayuz metinlerini Turkceye cevirir (veri\addon_cevirileri.txt).
# Lisansi izin veren addonlar (addonlar\*.zip) oyunda yoksa kurulur; kurulu olanin ustune yazilmaz.
#   Addon-Kur.ps1        cevirir; degisen her dosyayi once yedekler
#   Addon-Kur.ps1 geri   yedekleri geri koyar (sonradan degismis dosyaya dokunmaz)
param([string]$Is = 'kur', [string]$Klasor)
. (Join-Path $PSScriptRoot 'Ortak.ps1')
if (-not $Klasor) {
    if (Test-OyunAcik) { throw 'Oyun acik. Once oyunu kapat.' }
    $Klasor = Join-Path (Get-OyunKlasoru) 'data\Mods\Addons'
}
$yedekler = Join-Path $Yedek 'addonlar'; $secim = Join-Path $Cikti 'addon_secimi.txt'

if ($Is -eq 'geri') {
    $geri = 0; $atla = 0
    foreach ($y in Get-ChildItem -LiteralPath $yedekler -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -notlike '*_geri' } | Sort-Object Name -Descending) {
        foreach ($s in [IO.File]::ReadAllLines((Join-Path $y.FullName 'liste.txt'))) {
            $ozet, $yol = $s -split '\|', 2; $hedef = Join-Path $Klasor $yol
            if ((Test-Path -LiteralPath $hedef) -and (Get-Ozet $hedef) -eq $ozet) { Copy-Item -LiteralPath (Join-Path $y.FullName $yol) -Destination $hedef -Force; $geri++ } else { $atla++; Yaz-Gunluk "geri alinmadi: $yol" }
        }
        Rename-Item -LiteralPath $y.FullName -NewName ($y.Name + '_geri')
    }
    Write-Metin $secim 'hayir'
    Soyle "Geri alinan dosya: $geri, sonradan degistigi icin atlanan: $atla" Green
    return
}

$bayt = [Text.Encoding]::GetEncoding(28591)   # .lua dosyalarinda cevirmedigimiz baytlar aynen kalsin
function Get-Harf($s) { $s.Replace('ğ', 'g').Replace('Ğ', 'G').Replace('ş', 's').Replace('Ş', 'S').Replace('İ', 'I') }
function Get-Ascii($s) { (Get-Harf $s).Replace('ç', 'c').Replace('Ç', 'C').Replace('ö', 'o').Replace('Ö', 'O').Replace('ü', 'u').Replace('Ü', 'U').Replace('ı', 'i') }
$yeniYedek = Join-Path $yedekler (Get-Date -Format 'yyyy-MM-dd_HHmmss'); $script:degisen = 0; $script:bulunan = 0
function Save-Dosya($yol, [byte[]]$icerik) {
    $hedef = Join-Path $Klasor $yol; $eski = [IO.File]::ReadAllBytes($hedef)
    if ([Convert]::ToBase64String($eski) -ceq [Convert]::ToBase64String($icerik)) { return }
    $y = Join-Path $yeniYedek $yol; New-Item -ItemType Directory -Force (Split-Path -Parent $y) | Out-Null
    [IO.File]::WriteAllBytes($y, $eski)
    $sha = [Security.Cryptography.SHA256]::Create(); $ozet = [BitConverter]::ToString($sha.ComputeHash($icerik)).Replace('-', '')
    [IO.File]::AppendAllText((Join-Path $yeniYedek 'liste.txt'), "$ozet|$yol`r`n")
    [IO.File]::WriteAllBytes($hedef, $icerik); $script:degisen++
}
function Get-Utf16($t) { [byte[]](@(255, 254) + [Text.Encoding]::Unicode.GetBytes($t)) }

function Set-Bolum($tur, $yol, $ciftler) {
    $tam = Join-Path $Klasor $yol
    if (-not (Test-Path -LiteralPath $tam)) { Yaz-Gunluk "yok: $yol"; return }
    $script:bulunan++
    if ($tur -eq 'txt') {
        foreach ($c in $ciftler) {
            $d = "$yol\$($c[0]).txt"; $p = Join-Path $Klasor $d; if (-not (Test-Path -LiteralPath $p)) { Yaz-Gunluk "yok: $d"; continue }
            $eski = [IO.File]::ReadAllText($p); $yeni = Get-Harf $c[1].Trim()
            if ($eski -match '^\s*<CBAccentColor>') { $yeni = "<CBAccentColor>$yeni</CBAccentColor>" }
            if ($eski.StartsWith(' ')) { $yeni = " $yeni" }
            if ($eski.EndsWith(': ')) { $yeni += ' ' }
            Save-Dosya $d (Get-Utf16 $yeni)
        }
    } elseif ($tur -eq 'degistir') {
        $t = [IO.File]::ReadAllText($tam); foreach ($c in $ciftler) { $t = $t.Replace($c[0], (Get-Harf $c[1].Trim())) }
        Save-Dosya $yol (Get-Utf16 $t)
    } elseif ($tur -eq 'lua') {
        $t = $bayt.GetString([IO.File]::ReadAllBytes($tam)); $ek = @()
        foreach ($c in $ciftler) {
            $v = (Get-Ascii $c[1]).TrimEnd(); if ($v -cmatch '["\\]|[^\x20-\x7E]') { Yaz-Gunluk "gecersiz metin: $yol [$($c[0])]"; continue }
            $ek += "`t`t[ `"$($c[0])`" ] = `"$v`","
            # [ "anahtar" ] = "deger" - dosyadaki butun diller
            $re = [regex]('(?m)^(?!\s*--)([^\r\n]*\[\s*["'']' + [regex]::Escape($c[0].Trim()) + '\s*["'']\s*\]\s*=\s*)(["''])(?:\\.|(?!\2)[^\\\r\n])*\2')
            if (-not $re.IsMatch($t)) { Yaz-Gunluk "anahtar yok: $yol [$($c[0])]"; continue }
            $t = $re.Replace($t, { param($m) $m.Groups[1].Value + '"' + $v + '"' })
        }
        # AddonsTools'un Ingilizce tablosu bos gelir
        if ($yol -like 'AddonsTools\*') { $t = [regex]::Replace($t, '(?m)^\teng = \{\s*\},', { param($m) "`teng = {`r`n" + ($ek -join "`r`n") + "`r`n`t}," }) }
        Save-Dosya $yol $bayt.GetBytes($t)
    }
}

# Paketteki addonlar: yalnizca hic yoksa ve daha once kurmadiysak (kullanici sildiyse geri getirme)
$kayit = Join-Path $Cikti 'kurulan_addonlar.txt'
$onceki = @(if (Test-Path -LiteralPath $kayit) { [IO.File]::ReadAllLines($kayit) })
foreach ($a in @(([IO.File]::ReadAllText((Join-Path $Kok 'surum.json')) | ConvertFrom-Json).addonlar)) {
    if (-not $a -or $a.ad -notmatch '^\w+$' -or $onceki -contains $a.ad -or (Test-Path -LiteralPath (Join-Path $Klasor $a.ad))) { continue }
    try {
        $zip = Join-Path $Kok "addonlar\$($a.ad).zip"
        if (-not (Test-Path -LiteralPath $zip) -or (Get-Ozet $zip) -ne $a.sha256) {
            $depo = Read-Metin (Join-Path $Kok 'veri\depo.txt'); New-Item -ItemType Directory -Force (Split-Path -Parent $zip) | Out-Null
            Get-Dosya "https://raw.githubusercontent.com/$depo/main/addonlar/$($a.ad).zip" $a.sha256 $zip
        }
        $ac = Join-Path $Cikti 'addon_ac'; if (Test-Path -LiteralPath $ac) { Remove-Item -LiteralPath $ac -Recurse -Force }
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        [IO.Compression.ZipFile]::ExtractToDirectory($zip, $ac)
        New-Item -ItemType Directory -Force $Klasor | Out-Null
        Copy-Item -LiteralPath (Join-Path $ac $a.ad) -Destination $Klasor -Recurse
        Remove-Item -LiteralPath $ac -Recurse -Force
        [IO.File]::AppendAllText($kayit, "$($a.ad)`r`n")
        Soyle "Addon kuruldu: $($a.ad)" Green
    } catch { Soyle "Addon kurulamadi: $($a.ad) - $($_.Exception.Message)" DarkYellow }
}

$tur = $null; $yol = $null; $ciftler = @()
foreach ($s in [IO.File]::ReadAllLines((Join-Path $Kok 'veri\addon_cevirileri.txt')) + '[son]') {
    if ($s -match '^#' -or -not $s.Trim()) { continue }
    if ($s -match '^\[(\w+)(?: (.+))?\]$') {
        if ($tur) { Set-Bolum $tur $yol $ciftler }
        $tur = $Matches[1]; $yol = $Matches[2]; $ciftler = @()
        if ($yol -match '\.\.|:') { throw "gecersiz yol: $yol" }
    } else { $i = $s.IndexOf('|'); if ($i -gt 0) { $ciftler += , @($s.Substring(0, $i), $s.Substring($i + 1)) } }
}
if (-not $script:bulunan) { Soyle "Desteklenen addon bulunamadi: $Klasor" Yellow; return }
Write-Metin $secim 'evet'   # Turkce Oyna.bat her acilista cevirileri tazeler
Soyle "Addonlar Turkce. Yeni cevrilen dosya: $($script:degisen)" Green
