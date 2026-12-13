# Turkce metin paketini uretir: cikti\turkce.pak. Oyuna dokunmaz. Girdiler degismediyse hicbir sey yapmaz.
param([Parameter(Mandatory)][string]$Resmi)   # oyunun resmi (degistirilmemis) Texts.pak'i
. (Join-Path $PSScriptRoot 'Ortak.ps1')
$kaynak = Join-Path $Cikti 'ingilizce_kaynak.pak'; $korunan = Join-Path $Kok 'veri\korunan_adlar.txt'; $ek = Join-Path $Kok 'veri\ek_ceviriler.txt'
$sonuc = Join-Path $Cikti 'turkce.pak'; $damga = Join-Path $Cikti 'turkce_damga.txt'
$imza = (@($Resmi, $kaynak, $korunan, $ek) + @(Get-ChildItem -LiteralPath $PSScriptRoot -Filter *.cs | ForEach-Object { $_.FullName }) + $PSCommandPath | ForEach-Object { Get-Ozet $_ }) -join "`r`n"
if ((Test-Path -LiteralPath $sonuc) -and (Test-Path -LiteralPath $damga) -and (Read-Metin $damga) -eq $imza) { return }
Import-Cekirdek

# Turk istemcisinin metinleri bir kez kopyalanir; sonra o istemci silinebilir
$tr32 = Join-Path $Cikti 'tr_x86.pak'; $tr64 = Join-Path $Cikti 'tr_x64.pak'
if (-not (Test-Path -LiteralPath $tr32) -or -not (Test-Path -LiteralPath $tr64)) {
    $tr = Get-Klasor 'turk_istemcisi' ('Games\MyGames\Allods Online TR (TR)', 'MyGames\Allods Online TR (TR)', 'Games\Allods Online TR (TR)', 'Allods Online TR (TR)', 'Program Files (x86)\MyGames\Allods Online TR (TR)') `
        'data\Packs\Texts_x86.pak' 'Turk Allods istemcisi (MY.GAMES) bulunamadi. Turkce metinler oradan alinir. Klasorunu yapistir:' 'Allods Online TR'
    Copy-Item -LiteralPath (Join-Path $tr 'data\Packs\Texts_x86.pak') -Destination $tr32 -Force
    Copy-Item -LiteralPath (Join-Path $tr 'data\Packs\Texts_x64.pak') -Destination $tr64 -Force
}

$trEski = [AllodsPack]::ReadLines($tr32, [AllodsPack]::Single, $false)
$trEn = [AllodsPack]::ReadLines($tr64, [AllodsPack]::En, $true)
$trRu = [AllodsPack]::ReadLines($tr64, [AllodsPack]::Ru, $true)
$bilgi = ''
$harita = Join-Path $Cikti 'hizalama.txt'
if (Test-Path -LiteralPath $harita) { [int[]]$esleme = [IO.File]::ReadAllText($harita) -split ',' }
else {
    Soyle 'Turkce satirlar hizalaniyor (yalnizca ilk sefer, birkac dakika surebilir)...' Cyan
    $esleme = [AllodsAlign]::Align($trEski, $trEn, [ref]$bilgi); Yaz-Gunluk $bilgi
    Write-Metin $harita ($esleme -join ',')
}

Soyle 'Turkce metin paketi uretiliyor (yaklasik 1 dakika)...' Cyan
$ru = $null
$en = [AllodsPack]::English($Resmi, $kaynak, [ref]$ru)
$cikan = [AllodsMap]::Apply($trEski, $esleme, $trRu, $trEn, $ru, $en, [ref]$bilgi); Yaz-Gunluk $bilgi

# Addonlarin adiyla tanidigi buff, pet, boss adlari ve SaveRaid'in okudugu sorular Ingilizce kalir
$ad = New-Object 'System.Collections.Generic.HashSet[string]'
foreach ($s in [IO.File]::ReadAllLines($korunan)) { [void]$ad.Add($s) }
$soru = 'stop searching for a group and go there immediately|are you ready to go there|are you ready to queue up'
$zayif = 0; $kalan = 0
for ($i = 0; $i -lt $cikan.Count; $i++) {
    if (-not $cikan[$i]) { continue }
    $e = $en[$i]
    if ([AllodsAlign]::Score($cikan[$i], $e, [AllodsAlign]::Sig($cikan[$i]), [AllodsAlign]::Sig($e)) -lt 0.3) { $cikan[$i] = $null; $zayif++; continue }
    if ($e.Length -gt 400) { continue }
    $sade = ($e -replace '<[^>]*>', '').Trim().ToLowerInvariant()
    if ($ad.Contains($sade) -or $sade.StartsWith('rhythm:') -or $sade -match $soru) { $cikan[$i] = $null; $kalan++ }
}
Yaz-Gunluk "zayif eslesme: $zayif, addonlar icin Ingilizce birakilan: $kalan"
# Yanlis satira kaymis ceviriler
Yaz-Gunluk "duzeltilen: $([AllodsPack]::FixWrong($en, $ru, $cikan, [IO.File]::ReadAllLines($ek))) satir"
# Turk istemcisinde hic olmayan satirlar icin kendi cevirilerimiz
Yaz-Gunluk "ek ceviri: $([AllodsPack]::AddOwn($en, $cikan, [IO.File]::ReadAllLines($ek))) satir"
Soyle ([AllodsPack]::Build($Resmi, $en, $cikan, $sonuc)) Green
Write-Metin $damga $imza
