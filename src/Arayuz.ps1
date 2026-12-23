# Allods penceresi: dil (Turkce / English), OYNA ve addon klasoru kisayolu. Pencerenin kendisi src\AllodsPencere.cs'de,
# kendi is parcaciginda calisir; bu yuzden metin paketi hazirlanirken takilmaz. Addonlara dokunulmaz, yalnizca klasoru acilir.
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
if (-not ('AllodsPencere' -as [type])) {
    Add-Type -Path (Join-Path $PSScriptRoot 'AllodsPencere.cs') -ReferencedAssemblies System.Windows.Forms, System.Drawing
}

function Show-Arayuz($surum, $onceki) {
    # afisler: veri\gorsel_afis*.txt (herkese) ve launcher klasorundeki afis*.png / afis*.jpg (yalnizca o bilgisayarda)
    $afis = @(Get-ChildItem -LiteralPath (Join-Path $Kok 'veri') -Filter 'gorsel_afis*.txt' -File -ErrorAction SilentlyContinue | Sort-Object Name | ForEach-Object { $_.FullName }) +
            @(Get-ChildItem -LiteralPath $Kok -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^afis.*\.(png|jpg)$' } | Sort-Object Name | ForEach-Object { $_.FullName })
    # addon klasoru: oyun klasoru daha once bulunduysa hemen; yoksa oyun bulununca (Baslat.ps1) eklenir
    $addon = ''
    $ok = Join-Path $Cikti 'oyun_klasoru.txt'
    if (Test-Path -LiteralPath $ok) { $k = Read-Metin $ok; if ($k -and (Test-Path -LiteralPath (Join-Path $k 'data'))) { $addon = Join-Path $k 'data\Mods\Addons' } }
    $dil = if ($onceki -eq 'en') { 'en' } else { 'tr' }
    [AllodsPencere]::Ac($dil, [string]$surum, [string[]]$afis, $addon)
}

function Adim { }

# Pencerede OYNA'ya basilana (ya da pencere kapatilana) kadar bekler. Donus: tr / en / iptal
function Wait-Secim {
    while (-not $Arayuz.Secim) { Start-Sleep -Milliseconds 60 }
    $global:ATIlerleme = 0.04
    $Arayuz.Secim
}

# Baslat.ps1'in yazilari pencerenin altindaki durum satirina ve ilerleme cubuguna gider
function Add-Kayit($m) {
    if (-not $Arayuz -or $Arayuz.IsDisposed) { return }
    $m = ([string]$m) -replace 'Allods Turkce', 'Allods'
    if ($null -eq $global:ATIlerleme) { $global:ATIlerleme = 0.0 }
    if ($Arayuz.Secim) { $global:ATIlerleme = [Math]::Min(0.95, $global:ATIlerleme + 0.09) }
    if ($m -match 'baslatiliyor') { $global:ATIlerleme = 1.0 }
    $Arayuz.Durum($m, $global:ATIlerleme)
}
