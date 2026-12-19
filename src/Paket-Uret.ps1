# Turkce metin paketini uretir: cikti\turkce.pak. Oyuna dokunmaz. Girdiler degismediyse hicbir sey yapmaz.
param([Parameter(Mandatory)][string]$Resmi)   # oyunun resmi (degistirilmemis) Texts.pak'i
. (Join-Path $PSScriptRoot 'Ortak.ps1')
$kaynak = Join-Path $Cikti 'ingilizce_kaynak.pak'; $korunan = Join-Path $Kok 'veri\korunan_adlar.txt'; $ek = Join-Path $Kok 'veri\ek_ceviriler.txt'
$esleme = Join-Path $Kok 'veri\esleme.txt'; $trPak = Join-Path $Cikti 'tr_resmi.pak'
$sonuc = Join-Path $Cikti 'turkce.pak'; $damga = Join-Path $Cikti 'turkce_damga.txt'

# Resmi Turkce metin. Oyunun Turk surumu kurulu olmasa da olur: MY.GAMES'in herkese acik dagitim sunucusundan yalnizca metin
# dosyasi (7 MB) indirilir. Sunucu https desteklemiyor; inen dosyadan yalnizca parmak izi esleme.txt'de olan satirlar kullanilir.
# esleme.txt degisince (yeni Turkce metne gore hazirlanmis surum) dosya yeniden indirilir; inemezse eldeki kullanilir.
function Get-TurkceMetin {
    $trDamga = Join-Path $Cikti 'tr_resmi.txt'; $istenen = Get-Ozet $esleme; $var = Test-Path -LiteralPath $trPak
    if ($var -and (Test-Path -LiteralPath $trDamga) -and (Read-Metin $trDamga) -eq $istenen) { return }
    $hata = ''; $gecici = "$trPak.indirilen"
    try {
        Soyle 'Resmi Turkce metin MY.GAMES sunucusundan indiriliyor (yaklasik 7 MB)...' Cyan
        $liste = [string](Invoke-WebRequest -Uri 'https://static.gc.my.games/torrents/patches/allodstr0.xml' -UseBasicParsing -TimeoutSec 30).Content
        $surumler = @([regex]::Matches($liste, 'allodstrdistrib(\d+)\.torrent') | ForEach-Object { [int]$_.Groups[1].Value } | Sort-Object -Descending -Unique)
        if (-not $surumler) { throw 'surum listesi okunamadi' }
        foreach ($s in $surumler) { foreach ($sunucu in 'master', 'source') {
            try {
                Invoke-WebRequest -Uri "http://$sunucu.pkg.gc.my.games/packages/allodstrdistrib$s/data/Packs/Texts_x86.pak" -OutFile $gecici -UseBasicParsing -TimeoutSec 600
                [void][AllodsPack]::ReadLines($gecici, [AllodsPack]::Single, $false)   # bozuk inmisse hata verir
                Move-Item -LiteralPath $gecici -Destination $trPak -Force; Write-Metin $trDamga $istenen
                Yaz-Gunluk "resmi Turkce metin: surum $s, $sunucu"; return
            } catch { $hata = $_.Exception.Message; Yaz-Gunluk "Turkce metin $s/${sunucu}: $hata" }
        } }
    } catch { $hata = $_.Exception.Message; Yaz-Gunluk "Turkce metin: $hata" }
    finally { if (Test-Path -LiteralPath $gecici) { Remove-Item -LiteralPath $gecici -Force } }
    if ($var) { Soyle 'Resmi Turkce metin yenilenemedi, eldeki kullaniliyor.' DarkYellow; return }
    # Yedek yol: onceki surumun kopyasi ya da kurulu Turk istemcisi
    $eski = Join-Path $Cikti 'tr_x86.pak'
    if (-not (Test-Path -LiteralPath $eski)) {
        Soyle "Resmi Turkce metin indirilemedi: $hata" DarkYellow
        $tr = Get-Klasor 'turk_istemcisi' ('Games\MyGames\Allods Online TR (TR)', 'MyGames\Allods Online TR (TR)', 'Games\Allods Online TR (TR)', 'Allods Online TR (TR)', 'Program Files (x86)\MyGames\Allods Online TR (TR)') `
            'data\Packs\Texts_x86.pak' 'Internet baglantini denetleyip yeniden dene (Enter). Turk Allods istemcisi kuruluysa klasorunu yapistirabilirsin:' 'Allods Online TR'
        $eski = Join-Path $tr 'data\Packs\Texts_x86.pak'
    }
    Copy-Item -LiteralPath $eski -Destination $trPak -Force
}

Import-Cekirdek
Get-TurkceMetin
$imza = (@($Resmi, $kaynak, $trPak, $esleme, $korunan, $ek) + @(Get-ChildItem -LiteralPath $PSScriptRoot -Filter *.cs | ForEach-Object { $_.FullName }) + $PSCommandPath | ForEach-Object { Get-Ozet $_ }) -join "`r`n"
if ((Test-Path -LiteralPath $sonuc) -and (Test-Path -LiteralPath $damga) -and (Read-Metin $damga) -eq $imza) { return }
Soyle 'Turkce metin paketi uretiliyor (yaklasik 1 dakika)...' Cyan
$ru = $null
$en = [AllodsPack]::English($Resmi, $kaynak, [ref]$ru)
$bilgi = ''; $bulunan = 0.0
$cikan = [AllodsMap]::Apply([IO.File]::ReadAllLines($esleme), [AllodsPack]::ReadLines($trPak, [AllodsPack]::Single, $false), $ru, $en, [ref]$bulunan, [ref]$bilgi); Yaz-Gunluk $bilgi
if ($bulunan -lt 50) { Remove-Item -LiteralPath $trPak -Force; throw 'Inen resmi Turkce metin taninmadi. Yeniden dene; duzelmezse GitHub sayfasindan bildir.' }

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
