# Ortak ayarlar ve islevler
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$Kok    = Split-Path -Parent $PSScriptRoot
$Cikti  = Join-Path $Kok 'cikti'          # uretilen ve indirilen her sey (paylasilmaz)
$Yedek  = Join-Path $Kok 'yedek'
$Gunluk = Join-Path $Cikti 'gunluk.txt'
$Baslangic = Get-Date
New-Item -ItemType Directory -Force $Cikti, $Yedek | Out-Null
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

# C# derleyicisi, adinda Turkce harf olan kullanicilarin gecici klasorunde calismayabiliyor
if ($env:TEMP -match '[^\x00-\x7F]') { $env:TEMP = $env:TMP = (New-Item -ItemType Directory -Force (Join-Path $env:PUBLIC 'AllodsTurkce')).FullName }

function Yaz-Gunluk($m) { try { Add-Content -LiteralPath $Gunluk -Encoding UTF8 -Value ('{0:HH:mm:ss.fff} {1}' -f (Get-Date), $m) } catch {} }
function Soyle($m, $renk = 'Gray') { Write-Host "- $m" -ForegroundColor $renk; Yaz-Gunluk $m }
function Get-Ozet($p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash }
function Test-OyunAcik { [bool](Get-Process -Name 'AOgame' -ErrorAction SilentlyContinue) }
function Read-Metin($p) { [IO.File]::ReadAllText($p).Trim() }
function Write-Metin($p, $t) { [IO.File]::WriteAllText($p, $t, (New-Object Text.UTF8Encoding($false))) }

function Import-Cekirdek {
    if ('AllodsPack' -as [type]) { return }
    Add-Type -Path (Get-ChildItem -LiteralPath $PSScriptRoot -Filter *.cs | ForEach-Object { $_.FullName }) -ReferencedAssemblies System.Core, System.IO.Compression, System.IO.Compression.FileSystem
}

# Klasoru bir kez bulur, ayar dosyasina yazar; bulamazsa sorar
function Get-Klasor($ad, [string[]]$olasi, $denetim, $soru) {
    $ayar = Join-Path $Cikti "$ad.txt"
    if (Test-Path -LiteralPath $ayar) { $k = Read-Metin $ayar; if ($k -and (Test-Path -LiteralPath (Join-Path $k $denetim))) { return $k } }
    $bulunan = $null
    foreach ($d in [IO.DriveInfo]::GetDrives() | Where-Object { $_.IsReady -and $_.DriveType -eq 'Fixed' }) {
        foreach ($o in $olasi) { $k = Join-Path $d.Name $o; if (Test-Path -LiteralPath (Join-Path $k $denetim)) { $bulunan = $k; break } }
        if ($bulunan) { break }
    }
    if (-not $bulunan) {
        Write-Host $soru -ForegroundColor Yellow
        $bulunan = (Read-Host 'Klasor yolu').Trim().Trim('"')
        if (-not $bulunan -or -not (Test-Path -LiteralPath (Join-Path $bulunan $denetim))) { throw "Bu klasorde $denetim yok: $bulunan" }
    }
    Write-Metin $ayar $bulunan
    $bulunan
}
function Get-OyunKlasoru {
    Get-Klasor 'oyun_klasoru' ('VK Play\Аллоды Онлайн', 'VKPlay\Аллоды Онлайн', 'Games\VK Play\Аллоды Онлайн', 'Games\Аллоды Онлайн', 'Program Files\VK Play\Аллоды Онлайн', 'Program Files (x86)\VK Play\Аллоды Онлайн') `
        'data\Packs\Texts.pak' 'Rus Allods (VK Play) bulunamadi. Icinde "data" klasoru olan oyun klasorunu yapistir:'
}

# Dosyayi indirir; ozeti tutmazsa hedefe dokunmaz
function Get-Dosya($url, $sha, $hedef) {
    if ($url -notmatch '^https://') { throw "guvenli olmayan adres: $url" }
    $gecici = "$hedef.indirilen"
    try {
        Invoke-WebRequest -Uri $url -OutFile $gecici -UseBasicParsing -TimeoutSec 600
        if ((Get-Ozet $gecici) -ne $sha) { throw 'inen dosyanin ozeti tutmuyor' }
        Move-Item -LiteralPath $gecici -Destination $hedef -Force
    } finally { if (Test-Path -LiteralPath $gecici) { Remove-Item -LiteralPath $gecici -Force } }
}
