# Turkce metin paketini uretir: cikti\turkce.pak. Oyuna dokunmaz. Girdiler degismediyse hicbir sey yapmaz.
param([Parameter(Mandatory)][string]$Resmi)   # oyunun resmi (degistirilmemis) Texts.pak'i
. (Join-Path $PSScriptRoot 'Ortak.ps1')
$kaynak = Join-Path $Cikti 'ingilizce_kaynak.pak'; $korunan = Join-Path $Kok 'veri\korunan_adlar.txt'; $ek = Join-Path $Kok 'veri\ek_ceviriler.txt'
$esleme = Join-Path $Kok 'veri\esleme.txt'; $trPak = Join-Path $Cikti 'tr_resmi.pak'
$sonuc = Join-Path $Cikti 'turkce.pak'; $damga = Join-Path $Cikti 'turkce_damga.txt'; $ingSonuc = Join-Path $Cikti 'ingilizce.pak'

# Resmi Turkce metin. Oyunun Turk surumu kurulu olmasa da olur: MY.GAMES'in herkese acik dagitim sunucusundan yalnizca metin
# dosyasi indirilir. Turk istemcisi 64 bit oldu: dosya artik Texts.pak (yaklasik 34 MB; Turkce + ayni sirada Ingilizce).
# Eski Texts_x86.pak sunucuda yok. Sunucu https desteklemiyor; Turkce satirlar Ingilizce satirlarla eslestirilerek kullanilir.
# Turkce metin her gun en fazla bir kez denetlenir; yeni Turk surumu cikmissa yeniden indirilir, inemezse eldeki kullanilir.
function Get-TurkceMetin {
    $trDamga = Join-Path $Cikti 'tr_resmi.txt'; $var = Test-Path -LiteralPath $trPak
    $eldeki = if ((Test-Path -LiteralPath $trDamga) -and $var) { Read-Metin $trDamga } else { '' }
    $denetim = Join-Path $Cikti 'tr_denetim.txt'; $bugun = Get-Date -Format 'yyyy-MM-dd'
    if ($eldeki -like 'tr64:*' -and (Test-Path -LiteralPath $denetim) -and (Read-Metin $denetim) -eq $bugun) { return }
    if ($var -and (Test-Path -LiteralPath $trDamga) -and (Read-Metin $trDamga) -eq $istenen) { return }
    $hata = ''; $gecici = "$trPak.indirilen"
    try {
        $liste = [string](Invoke-WebRequest -Uri 'https://static.gc.my.games/torrents/patches/allodstr0.xml' -UseBasicParsing -TimeoutSec 30).Content
        $surumler = @([regex]::Matches($liste, 'allodstrdistrib(\d+)\.torrent') | ForEach-Object { [int]$_.Groups[1].Value } | Sort-Object -Descending -Unique)
        if (-not $surumler) { throw 'surum listesi okunamadi' }
        if ($eldeki -eq "tr64:$($surumler[0])") { Write-Metin $denetim $bugun; return }
        Soyle "Resmi Turkce metin (Turk surumu $($surumler[0])) MY.GAMES sunucusundan indiriliyor (yaklasik 34 MB)..." Cyan
        foreach ($s in $surumler) { foreach ($sunucu in 'master', 'source') {
            try {
                Invoke-WebRequest -Uri "http://$sunucu.pkg.gc.my.games/packages/allodstrdistrib$s/data/Packs/Texts.pak" -OutFile $gecici -UseBasicParsing -TimeoutSec 900
                [void][AllodsPack]::ReadLines($gecici, [AllodsPack]::Tr, $true)   # bozuk inmisse hata verir
                Move-Item -LiteralPath $gecici -Destination $trPak -Force; Write-Metin $trDamga "tr64:$s"; Write-Metin $denetim $bugun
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
            'data\Packs' 'Internet baglantini denetleyip yeniden dene (Enter). Turk Allods istemcisi kuruluysa klasorunu yapistirabilirsin:' 'Allods Online TR'
        # yeni istemcide Texts.pak, eskisinde Texts_x86.pak
        $eski = Join-Path $tr 'data\Packs\Texts.pak'
        if (-not (Test-Path -LiteralPath $eski) -or -not [AllodsPack]::Has($eski, [AllodsPack]::Tr)) { $eski = Join-Path $tr 'data\Packs\Texts_x86.pak' }
        if (-not (Test-Path -LiteralPath $eski)) { throw "Turk istemcisinde metin dosyasi bulunamadi: $tr" }
    }
    Copy-Item -LiteralPath $eski -Destination $trPak -Force
}

Import-Cekirdek
Get-TurkceMetin
# Turkce harfler (ğ ş İ): cikti\turkce_harfler.txt 'acik' ise oldugu gibi, yoksa g s I. Pencereden degistirilir.
$harfAyar = Join-Path $Cikti 'turkce_harfler.txt'
[AllodsPack]::KeepLetters = (Test-Path -LiteralPath $harfAyar) -and (Read-Metin $harfAyar) -eq 'acik'
$imza = ((@($Resmi, $kaynak, $trPak, $esleme, $korunan, $ek) + @(Get-ChildItem -LiteralPath $PSScriptRoot -Filter *.cs | ForEach-Object { $_.FullName }) + $PSCommandPath | ForEach-Object { Get-Ozet $_ }) + "harfler:$([AllodsPack]::KeepLetters)") -join "`r`n"
if ((Test-Path -LiteralPath $sonuc) -and (Test-Path -LiteralPath $ingSonuc) -and (Test-Path -LiteralPath $damga) -and (Read-Metin $damga) -eq $imza) { return }
Soyle 'Turkce ve Ingilizce metin paketleri uretiliyor (yaklasik 1 dakika)...' Cyan
$ru = $null
$en = [AllodsPack]::English($Resmi, $kaynak, [ref]$ru)
# Ingilizce secenegi: HerasX'in tam Ingilizcesi, oyunun bu surumune gore hizalanmis (Turkce eklenmeden once)
# Oyun Rus surumunde sayi degistirdiyse (gorev adedi, bedel, kusak numarasi) Rusca satirdaki guncel sayi Ingilizceye de yazilir
$ingilizceSayi = $en.Clone(); Yaz-Gunluk "Ingilizce satirlarda sayi esitlenen: $([AllodsPack]::SyncEnglish($ru, $en, $ingilizceSayi)) satir"
Yaz-Gunluk "Ingilizce paket: $([AllodsPack]::Build($Resmi, $ingilizceSayi, (New-Object 'string[]' 0), $ingSonuc))"
if ($Arayuz) { Adim }
$bilgi = ''; $bulunan = 0.0
# Yeni Turk paketi: Ingilizce satirlarla eslestirilir. Eski 32 bit paket (eski kopya ya da eski Turk istemcisi): esleme.txt ile.
$yeni = [AllodsPack]::Has($trPak, [AllodsPack]::Tr)
if ($yeni) {
    $cikan = [AllodsMap]::ApplyEnglish([AllodsPack]::ReadLines($trPak, [AllodsPack]::Tr, $true), [AllodsPack]::ReadLines($trPak, [AllodsPack]::En, $true), $ru, $en, [ref]$bulunan, [ref]$bilgi)
} else {
    $cikan = [AllodsMap]::Apply([IO.File]::ReadAllLines($esleme), [AllodsPack]::ReadLines($trPak, [AllodsPack]::Single, $false), $ru, $en, [ref]$bulunan, [ref]$bilgi)
}
Yaz-Gunluk $bilgi
if ($bulunan -lt 50) { Remove-Item -LiteralPath $trPak -Force; throw 'Inen resmi Turkce metin taninmadi. Yeniden dene; duzelmezse GitHub sayfasindan bildir.' }

# Addonlarin adiyla tanidigi buff, pet, boss adlari ve SaveRaid'in okudugu sorular Ingilizce kalir
$ad = New-Object 'System.Collections.Generic.HashSet[string]'
foreach ($s in [IO.File]::ReadAllLines($korunan)) { [void]$ad.Add($s) }
$soru = 'stop searching for a group and go there immediately|are you ready to go there|are you ready to queue up'
$zayif = 0; $kalan = 0
for ($i = 0; $i -lt $cikan.Count; $i++) {
    if (-not $cikan[$i]) { continue }
    $e = $en[$i]
    # eski yontemde satir kaymasi olabilir; yeni yontem ayni Ingilizce satiri buldugu icin bu denetime gerek yok
    if (-not $yeni -and [AllodsAlign]::Score($cikan[$i], $e, [AllodsAlign]::Sig($cikan[$i]), [AllodsAlign]::Sig($e)) -lt 0.3) { $cikan[$i] = $null; $zayif++; continue }
    if ($e.Length -gt 400) { continue }
    $sade = ($e -replace '<[^>]*>', '').Trim().ToLowerInvariant()
    if ($ad.Contains($sade) -or $sade.StartsWith('rhythm:') -or $sade -match $soru) { $cikan[$i] = $null; $kalan++ }
}
Yaz-Gunluk "zayif eslesme: $zayif, addonlar icin Ingilizce birakilan: $kalan"
# Yanlis satira kaymis ceviriler
Yaz-Gunluk "duzeltilen: $([AllodsPack]::FixWrong($en, $ru, $cikan, [IO.File]::ReadAllLines($ek))) satir"
# Turkce satirlarda da eski sayilar kalabilir (resmi Turkce Ingilizce satira baglidir): Rusca satirdaki guncel sayi esas
Yaz-Gunluk "Turkce satirlarda sayi esitlenen: $([AllodsPack]::SyncTurkish($ru, $en, $cikan)) satir"
$enOrijinal = $en.Clone()
# Turk istemcisinde hic olmayan satirlar icin kendi cevirilerimiz
$ekSatirlar = [IO.File]::ReadAllLines($ek)
Yaz-Gunluk "ek ceviri: $([AllodsPack]::AddOwn($en, $cikan, $ekSatirlar)) satir"
# Rusca satira bagli ceviriler: Avrupa ve Turk surumunde olmayan, yalnizca Rus surumundeki satirlar
Yaz-Gunluk "Rusca satira bagli ek ceviri: $([AllodsPack]::AddOwnRussian($en, $ru, $cikan, $ekSatirlar)) satir"
# Ceviri eklenmemis (Ingilizce kalan) satirlar da guncel sayiyla
[void][AllodsPack]::SyncEnglish($ru, $enOrijinal, $en)
Soyle ([AllodsPack]::Build($Resmi, $en, $cikan, $sonuc)) Green
Write-Metin $damga $imza
