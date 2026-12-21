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
# $Arayuz: Baslat.ps1'deki dil secim penceresi (yoksa $null). Varsa yazilar orada da gorunur, sorular pencereyle sorulur.
function Soyle($m, $renk = 'Gray') { Write-Host "- $m" -ForegroundColor $renk; Yaz-Gunluk $m; if ($Arayuz) { Add-Kayit $m } }
function Bekle($saniye) { $son = (Get-Date).AddSeconds($saniye); do { if ($Arayuz) { Adim }; Start-Sleep -Milliseconds 30 } while ((Get-Date) -lt $son) }
function Sor($soru, $kisa) {
    # AllodsTrium.exe ile acildiysa konsol gizlidir: soru her zaman pencereyle sorulur
    if (($Arayuz -and -not $Arayuz.IsDisposed) -or $env:ATRIUM_EXE) { Add-Type -AssemblyName Microsoft.VisualBasic; return [string][Microsoft.VisualBasic.Interaction]::InputBox($soru, 'Allods Trium', '') }
    Write-Host $soru -ForegroundColor Yellow; Read-Host $kisa
}
function Get-Ozet($p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash }
function Test-OyunAcik { [bool](Get-Process -Name 'AOgame' -ErrorAction SilentlyContinue) }
function Read-Metin($p) { [IO.File]::ReadAllText($p).Trim() }
function Write-Metin($p, $t) { [IO.File]::WriteAllText($p, $t, (New-Object Text.UTF8Encoding($false))) }

function Import-Cekirdek {
    if ('AllodsPack' -as [type]) { return }
    Add-Type -Path (Get-ChildItem -LiteralPath $PSScriptRoot -Filter *.cs | ForEach-Object { $_.FullName }) -ReferencedAssemblies System.Core, System.IO.Compression, System.IO.Compression.FileSystem
}

# Klasoru bir kez bulur, ayar dosyasina yazar; bulamazsa sorar
# Windows'un kurulu programlar listesi
function Get-Kurulu($ad) {
    Get-ItemProperty 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*' -ErrorAction SilentlyContinue |
        Where-Object { $_.PSObject.Properties['DisplayName'] -and $_.DisplayName -eq $ad }
}

# Oyunu acacak program: Astrum Play veya VK Play. Donus: Ad, Adres
function Get-Baslatici {
    $var = @{}
    foreach ($sema in 'mailrugames', 'vkplay', 'astrumplay') {
        $komut = [string](Get-ItemProperty "Registry::HKEY_CLASSES_ROOT\$sema\shell\open\command" -ErrorAction SilentlyContinue).'(default)'
        if ($komut -notmatch '^"?([^"]+?\.exe)"?' -or -not (Test-Path -LiteralPath $Matches[1])) { continue }
        # eski mailrugames adresi ikisinden birine ait olabilir
        $kim = if ((Split-Path -Leaf $Matches[1]) -like 'Astrum*') { 'astrum' } else { 'vk' }
        $var[$kim] = [pscustomobject]@{ Ad = $(if ($kim -eq 'astrum') { 'Astrum Play' } else { 'VK Play' }); Adres = "${sema}://play/0.359" }
    }
    if ($var.Count -eq 0) { throw 'Astrum Play veya VK Play bulunamadi. Birini kurup oyunu oradan bir kez ac, sonra tekrar dene.' }
    # ikisi de varsa: kullanicinin secimi, yoksa oyunu kurmus olan, o da belli degilse sor
    $ayar = Join-Path $Cikti 'baslatici.txt'
    $sec = if (Test-Path -LiteralPath $ayar) { (Read-Metin $ayar).ToLowerInvariant() }
    if ($sec -and $var.ContainsKey($sec)) { return $var[$sec] }
    if ($var.Count -eq 1) { return @($var.Values)[0] }
    $kuran = @(Get-Kurulu 'Аллоды Онлайн' | ForEach-Object { [string]$_.UninstallString }) -join ' '
    if ($kuran -match 'astrumplay://') { return $var['astrum'] }
    if ($kuran -match '(vkplay|mailrugames)://') { return $var['vk'] }
    $sec = if ((Sor 'Oyunu hangisiyle aciyorsun?  1 = Astrum Play   2 = VK Play' 'Secim').Trim() -eq '2') { 'vk' } else { 'astrum' }
    Write-Metin $ayar $sec
    $var[$sec]
}

function Get-Klasor($ad, [string[]]$olasi, $denetim, $soru, $kuruluAd) {
    $ayar = Join-Path $Cikti "$ad.txt"
    if (Test-Path -LiteralPath $ayar) { $k = Read-Metin $ayar; if ($k -and (Test-Path -LiteralPath (Join-Path $k $denetim))) { return $k } }
    $bulunan = Get-Kurulu $kuruluAd | ForEach-Object { [string]$_.InstallLocation } | Where-Object { $_ -and (Test-Path -LiteralPath (Join-Path $_ $denetim)) } | Select-Object -First 1
    if ($bulunan) { $bulunan = $bulunan.TrimEnd('\') }
    foreach ($d in [IO.DriveInfo]::GetDrives() | Where-Object { $_.IsReady -and $_.DriveType -eq 'Fixed' }) {
        if ($bulunan) { break }
        foreach ($o in $olasi) { $k = Join-Path $d.Name $o; if (Test-Path -LiteralPath (Join-Path $k $denetim)) { $bulunan = $k; break } }
    }
    if (-not $bulunan) {
        $bulunan = ([string](Sor $soru 'Klasor yolu')).Trim().Trim('"')
        if (-not $bulunan -or -not (Test-Path -LiteralPath (Join-Path $bulunan $denetim))) { throw "Bu klasorde $denetim yok: $bulunan" }
    }
    Write-Metin $ayar $bulunan
    $bulunan
}
function Get-OyunKlasoru {
    Get-Klasor 'oyun_klasoru' ('VK Play\Аллоды Онлайн', 'Astrum Play\Аллоды Онлайн', 'AstrumPlay\Аллоды Онлайн', 'Games\Astrum Play\Аллоды Онлайн', 'VKPlay\Аллоды Онлайн', 'Games\VK Play\Аллоды Онлайн', 'Games\Аллоды Онлайн', 'Program Files\VK Play\Аллоды Онлайн', 'Program Files (x86)\VK Play\Аллоды Онлайн') `
        'data\Packs\Texts.pak' 'Rus Allods (Astrum Play / VK Play) bulunamadi. Icinde "data" klasoru olan oyun klasorunu yapistir:' 'Аллоды Онлайн'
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
