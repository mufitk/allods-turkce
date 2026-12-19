# Dile gore addon: Turkce baslatinca launcher klasorundeki addonlar\tr icindeki addonlar oyuna kurulur, oyundaki ayni adli
# (Ingilizce) addonlar once yedek\addonlar_en'e alinir. Ingilizce ya da Rusca baslatinca yedekten geri konur, oyunda
# onceden olmayan Turkce addonlar kaldirilir. Addon .pak dosyasi ya da klasor olabilir. Oyun kapaliyken cagrilir.
# Addon dosyalari bu depoya konmaz (addonlar\ .gitignore'da); kullanici kendi Turkce addonlarini addonlar\tr'ye koyar.

function Get-AddonOzet($yol) {
    if (Test-Path -LiteralPath $yol -PathType Leaf) { return Get-Ozet $yol }
    if (-not (Test-Path -LiteralPath $yol)) { return '' }
    $dosyalar = @(Get-ChildItem -LiteralPath $yol -Recurse -File | Sort-Object FullName)
    ($dosyalar | ForEach-Object { $_.FullName.Substring($yol.Length) + ':' + (Get-Ozet $_.FullName) }) -join ';'
}

function Copy-Addon($kaynak, $hedef) {
    if (Test-Path -LiteralPath $hedef) { Remove-Item -LiteralPath $hedef -Recurse -Force }
    Copy-Item -LiteralPath $kaynak -Destination $hedef -Recurse -Force
}

# Donus: degisen addon sayisi
function Set-Addonlar($oyun, $dil) {
    $hedefKlasor = Join-Path $oyun 'data\Mods\Addons'
    $trKlasor = Join-Path $Kok 'addonlar\tr'
    $yedekKlasor = Join-Path $Yedek 'addonlar_en'
    $durum = Join-Path $Yedek 'addon_durum.txt'      # satir: ad|var (oyunda Ingilizcesi vardi) ya da ad|yok
    if (-not (Test-Path -LiteralPath $hedefKlasor)) { return 0 }
    $kurulu = [ordered]@{}
    if (Test-Path -LiteralPath $durum) {
        foreach ($s in [IO.File]::ReadAllLines($durum)) { $p = $s.Split('|'); if ($p.Count -eq 2 -and $p[0]) { $kurulu[$p[0]] = $p[1] } }
    }
    $degisen = 0
    if ($dil -eq 'tr') {
        $trAddonlar = @(if (Test-Path -LiteralPath $trKlasor) { Get-ChildItem -LiteralPath $trKlasor })
        # addonlar\tr'den cikarilmis olanlari once geri al
        foreach ($ad in @($kurulu.Keys)) {
            if ($trAddonlar.Name -contains $ad) { continue }
            Restore-Addon $ad $kurulu[$ad] $hedefKlasor $yedekKlasor; $kurulu.Remove($ad); $degisen++
        }
        foreach ($a in $trAddonlar) {
            $hedef = Join-Path $hedefKlasor $a.Name
            if (-not $kurulu.Contains($a.Name)) {
                if (Test-Path -LiteralPath $hedef) {
                    New-Item -ItemType Directory -Force $yedekKlasor | Out-Null
                    Copy-Addon $hedef (Join-Path $yedekKlasor $a.Name); $kurulu[$a.Name] = 'var'
                } else { $kurulu[$a.Name] = 'yok' }
                # durum her adimda yazilir: yarida kesilirse yedek kaybolmaz
                Write-Metin $durum (($kurulu.Keys | ForEach-Object { "$_|$($kurulu[$_])" }) -join "`r`n")
            }
            if ((Get-AddonOzet $a.FullName) -ne (Get-AddonOzet $hedef)) { Copy-Addon $a.FullName $hedef; $degisen++; Yaz-Gunluk "Turkce addon kuruldu: $($a.Name)" }
        }
    } else {
        foreach ($ad in @($kurulu.Keys)) { Restore-Addon $ad $kurulu[$ad] $hedefKlasor $yedekKlasor; $kurulu.Remove($ad); $degisen++ }
    }
    if ($kurulu.Count) { Write-Metin $durum (($kurulu.Keys | ForEach-Object { "$_|$($kurulu[$_])" }) -join "`r`n") }
    elseif (Test-Path -LiteralPath $durum) { Remove-Item -LiteralPath $durum -Force }
    $degisen
}

function Restore-Addon($ad, $vardi, $hedefKlasor, $yedekKlasor) {
    $hedef = Join-Path $hedefKlasor $ad; $yedek = Join-Path $yedekKlasor $ad
    if ($vardi -eq 'var') {
        if (-not (Test-Path -LiteralPath $yedek)) { Yaz-Gunluk "addon yedegi yok, dokunulmadi: $ad"; return }
        Copy-Addon $yedek $hedef; Remove-Item -LiteralPath $yedek -Recurse -Force
    } elseif (Test-Path -LiteralPath $hedef) { Remove-Item -LiteralPath $hedef -Recurse -Force }
    Yaz-Gunluk "Ingilizce addon geri kondu: $ad"
}
