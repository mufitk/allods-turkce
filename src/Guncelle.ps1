# Internetten guncelleme. Baglanti yoksa ya da bir sey ters giderse eldeki surumle devam edilir.
. (Join-Path $PSScriptRoot 'Ortak.ps1')
$IngilizceSurum = 'https://raw.githubusercontent.com/HerasX/Allods-English/main/version.json'

# 1) Bu proje. veri\depo.txt: GitHub "kullanici/depo". Donus: $true = dosyalar yenilendi
function Update-Proje {
    $depo = Read-Metin (Join-Path $Kok 'veri\depo.txt')
    if ($depo -notmatch '^[\w.-]+/[\w.-]+$') { return $false }
    $gecici = Join-Path $Cikti 'guncelleme'
    try {
        $adres = "https://raw.githubusercontent.com/$depo/main/"
        $yeni  = Invoke-RestMethod -Uri ($adres + 'surum.json') -UseBasicParsing -TimeoutSec 10
        $eldeki = [IO.File]::ReadAllText((Join-Path $Kok 'surum.json')) | ConvertFrom-Json
        if ([int]$yeni.surum -le [int]$eldeki.surum) { Soyle "Allods Turkce guncel (surum $($eldeki.surum))."; return $false }
        Soyle "Allods Turkce surum $($yeni.surum) indiriliyor..." Cyan
        if (Test-Path -LiteralPath $gecici) { Remove-Item -LiteralPath $gecici -Recurse -Force }
        $degisen = @(foreach ($d in $yeni.dosyalar) {
            # yalnizca bu klasorun bilinen dosya turleri; ust klasore cikilamaz
            if ($d.yol -notmatch '^((src|veri)/)?[\w -]+\.(ps1|cs|txt|bat|md)$') { throw "beklenmeyen dosya adi: $($d.yol)" }
            $yerel = Join-Path $Kok $d.yol
            if ((Test-Path -LiteralPath $yerel) -and (Get-Ozet $yerel) -eq $d.sha256) { continue }
            $hedef = Join-Path $gecici $d.yol
            New-Item -ItemType Directory -Force (Split-Path -Parent $hedef) | Out-Null
            Get-Dosya ($adres + [Uri]::EscapeUriString($d.yol)) $d.sha256 $hedef
            $d.yol
        })
        # hepsi eksiksiz indikten sonra yerlestir
        foreach ($y in $degisen) { Copy-Item -LiteralPath (Join-Path $gecici $y) -Destination (Join-Path $Kok $y) -Force }
        Write-Metin (Join-Path $Kok 'surum.json') ($yeni | ConvertTo-Json -Depth 4)
        Soyle "Allods Turkce surum $($yeni.surum) kuruldu ($($degisen.Count) dosya)." Green
        return $true
    } catch { Soyle "Allods Turkce guncellenemedi, eldeki surumle devam ediliyor: $($_.Exception.Message)" DarkYellow; return $false }
    finally { if (Test-Path -LiteralPath $gecici) { Remove-Item -LiteralPath $gecici -Recurse -Force } }
}

# 2) Tam Ingilizce metin (HerasX/Allods-English). Yeni surum ciktiginda Turkce paket de yeniden uretilir.
function Update-Ingilizce {
    $pak = Join-Path $Cikti 'ingilizce_kaynak.pak'; $damga = Join-Path $Cikti 'ingilizce_surum.txt'
    try {
        $bilgi = Invoke-RestMethod -Uri $IngilizceSurum -UseBasicParsing -TimeoutSec 10
        if ((Test-Path -LiteralPath $pak) -and (Test-Path -LiteralPath $damga) -and (Read-Metin $damga) -eq $bilgi.pak_sha256) { Soyle "Ingilizce kaynak metin (HerasX) guncel (surum $($bilgi.version))."; return }
        if ($bilgi.pak_url -notmatch '^https://github\.com/HerasX/Allods-English/') { throw "beklenmeyen adres: $($bilgi.pak_url)" }
        Soyle "Ingilizce kaynak metin (HerasX) surum $($bilgi.version) indiriliyor (yaklasik 18 MB)..." Cyan
        Get-Dosya $bilgi.pak_url $bilgi.pak_sha256 $pak
        Write-Metin $damga $bilgi.pak_sha256
    } catch {
        if (-not (Test-Path -LiteralPath $pak)) { throw "Ingilizce kaynak metin (HerasX) indirilemedi: $($_.Exception.Message)" }
        Soyle "Ingilizce kaynak metin (HerasX) guncellenemedi, eldeki kullaniliyor: $($_.Exception.Message)" DarkYellow
    }
}
