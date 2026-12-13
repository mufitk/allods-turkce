# Yalnizca projeyi yayimlayan icin: GitHub'a yuklemeden once calistir. surum.json'u yeniler; kullanicilar yeni surumu boyle fark eder.
$kok = Split-Path -Parent $PSScriptRoot; $json = Join-Path $kok 'surum.json'
$surum = if (Test-Path -LiteralPath $json) { [int]([IO.File]::ReadAllText($json) | ConvertFrom-Json).surum + 1 } else { 1 }
$dosyalar = @(Get-ChildItem -LiteralPath $kok -File) + @(Get-ChildItem -LiteralPath (Join-Path $kok 'src'), (Join-Path $kok 'veri') -File) |
    Where-Object { $_.Extension -in '.ps1', '.cs', '.txt', '.bat', '.md' } |
    ForEach-Object { [ordered]@{ yol = $_.FullName.Substring($kok.Length + 1).Replace('\', '/'); sha256 = (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash } }
# ayri alan: eski surumlerin guncelleyicisi "dosyalar" icinde zip kabul etmez
$addonlar = @(Get-ChildItem -LiteralPath (Join-Path $kok 'addonlar') -Filter *.zip -File | ForEach-Object { [ordered]@{ ad = $_.BaseName; yol = "addonlar/$($_.Name)"; sha256 = (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash } })
[IO.File]::WriteAllText($json, ([ordered]@{ surum = $surum; dosyalar = @($dosyalar); addonlar = $addonlar } | ConvertTo-Json -Depth 4), (New-Object Text.UTF8Encoding($false)))
Write-Host "surum.json hazir: surum $surum, $(@($dosyalar).Count) dosya"
