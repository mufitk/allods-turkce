# AllodsTrium.exe uretir: launcher dosyalari (surum.json'daki liste + surum.json) exe'ye zip olarak gomulur.
# Kullanim: powershell -ExecutionPolicy Bypass -File tools\kurulum\Derle.ps1 [-Kok <launcher klasoru>] [-Cikti <exe yolu>]
# Windows'ta hazir gelen .NET Framework C# derleyicisi kullanilir; ek bir sey kurmak gerekmez.
param(
    [string]$Kok = (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)),
    [string]$Cikti = (Join-Path (Split-Path -Parent $PSScriptRoot) 'AllodsTrium.exe')
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem, System.Drawing

$csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
if (-not (Test-Path -LiteralPath $csc)) { $csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework\v4.0.30319\csc.exe' }
$gecici = Join-Path ([IO.Path]::GetTempPath()) ('AllodsTrium_' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force $gecici | Out-Null
try {
    # 1) zip: yalnizca launcher'in kendi dosyalari (oyun metni, addon, kullanici dosyasi yok)
    $zip = Join-Path $gecici 'paket.zip'
    $liste = @(([IO.File]::ReadAllText((Join-Path $Kok 'surum.json')) | ConvertFrom-Json).dosyalar | ForEach-Object { $_.yol }) + 'surum.json'
    $fs = [IO.File]::Open($zip, 'Create')
    $za = New-Object System.IO.Compression.ZipArchive($fs, [System.IO.Compression.ZipArchiveMode]::Create)
    foreach ($y in $liste) {
        $kaynak = Join-Path $Kok $y
        if (-not (Test-Path -LiteralPath $kaynak)) { throw "eksik dosya: $y" }
        [void][System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($za, $kaynak, $y.Replace('\', '/'), [System.IO.Compression.CompressionLevel]::Optimal)
    }
    $za.Dispose(); $fs.Dispose()

    # 2) simge: koyu camgobegi zemin, altin cerceve, "AT" (kucuk boyda "A"); PNG'li .ico
    $boylar = 256, 48, 32, 16; $pngler = @()
    foreach ($b in $boylar) {
        $bm = New-Object System.Drawing.Bitmap($b, $b); $g = [System.Drawing.Graphics]::FromImage($bm)
        $g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'AntiAliasGridFit'; $g.Clear([System.Drawing.Color]::Transparent)
        $k = [Math]::Max(2, [int]($b / 8)); $yol = New-Object System.Drawing.Drawing2D.GraphicsPath; $d = $k * 2; $w = $b - 1
        $yol.AddArc(0, 0, $d, $d, 180, 90); $yol.AddArc($w - $d, 0, $d, $d, 270, 90); $yol.AddArc($w - $d, $w - $d, $d, $d, 0, 90); $yol.AddArc(0, $w - $d, $d, $d, 90, 90); $yol.CloseFigure()
        $zb = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Point(0, 0)), (New-Object System.Drawing.Point(0, $b)), [System.Drawing.Color]::FromArgb(24, 62, 64), [System.Drawing.Color]::FromArgb(8, 26, 28))
        $g.FillPath($zb, $yol)
        $g.DrawPath((New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(224, 183, 98), [float][Math]::Max(1, $b / 22))), $yol)
        $yazi = if ($b -ge 48) { 'AT' } else { 'A' }
        $so = New-Object System.Drawing.StringFormat; $so.Alignment = 'Center'; $so.LineAlignment = 'Center'
        $ab = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Point(0, [int]($b * 0.2))), (New-Object System.Drawing.Point(0, [int]($b * 0.8))), [System.Drawing.Color]::FromArgb(252, 228, 166), [System.Drawing.Color]::FromArgb(186, 132, 56))
        $g.DrawString($yazi, (New-Object System.Drawing.Font('Georgia', [float]($b * $(if ($yazi -eq 'A') { 0.62 } else { 0.42 })), [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)), $ab, (New-Object System.Drawing.RectangleF(0, [float]($b * 0.03), $b, $b)), $so)
        $g.Dispose(); $ms = New-Object IO.MemoryStream; $bm.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png); $pngler += , $ms.ToArray()
    }
    $ico = Join-Path $gecici 'simge.ico'
    $bw = New-Object IO.BinaryWriter([IO.File]::Open($ico, 'Create'))
    $bw.Write([uint16]0); $bw.Write([uint16]1); $bw.Write([uint16]$boylar.Count)
    $konum = 6 + 16 * $boylar.Count
    for ($i = 0; $i -lt $boylar.Count; $i++) {
        $b = $boylar[$i]; $e = if ($b -ge 256) { 0 } else { $b }
        $bw.Write([byte]$e); $bw.Write([byte]$e); $bw.Write([byte]0); $bw.Write([byte]0); $bw.Write([uint16]1); $bw.Write([uint16]32)
        $bw.Write([uint32]$pngler[$i].Length); $bw.Write([uint32]$konum); $konum += $pngler[$i].Length
    }
    foreach ($p in $pngler) { $bw.Write($p) }
    $bw.Close()

    # 3) derleme
    $cs = Join-Path $PSScriptRoot 'AllodsTrium.cs'
    $cikis = & $csc /nologo /target:winexe /optimize+ "/out:$Cikti" "/win32icon:$ico" "/resource:$zip,paket.zip" `
        /r:System.dll /r:System.Core.dll /r:Microsoft.CSharp.dll /r:System.Windows.Forms.dll /r:System.IO.Compression.dll /r:System.IO.Compression.FileSystem.dll $cs 2>&1
    if ($LASTEXITCODE -ne 0) { throw "derleme hatasi:`r`n$($cikis -join "`r`n")" }
    $o = Get-Item -LiteralPath $Cikti
    "AllodsTrium.exe hazir: $($o.FullName) ($([Math]::Round($o.Length / 1KB)) KB, $($liste.Count) dosya)"
}
finally { Remove-Item -LiteralPath $gecici -Recurse -Force -ErrorAction SilentlyContinue }
