# Dile gore addon: her dilin (tr / en / ru) kendi addon klasoru vardir; kullanici addonlarini o klasore koyar.
# Oyun bir dilde acilirken o dilin klasorundeki (pencerede isaretli) addonlar oyuna kurulur. Oyunda ayni adli addon
# varsa once yedek\addonlar_en'e alinir. Dil degisince onceki dilin kurduklari kaldirilir, yedekler geri konur.
# Klasorde olmayan, oyunda zaten duran addonlara dokunulmaz. Addon .pak dosyasi ya da klasor olabilir. Oyun kapaliyken cagrilir.
# Ayarlar: cikti\addon_ayar.json, ornek: {"tr": {"klasor": "D:\\Allods\\addons-tr", "kapali": ["BigBoy"]}, "en": {...}}
# Varsayilan klasorler launcher klasorunde addons-tr, addons-en, addons-ru.
# Bir addon'un oyunda baska ad(lar)daki addonlarin yerine gecmesi: o dilin klasorunde yerine.json (istege bagli), ornek:
#   {"BigBoyTR": ["BigBoy"], "Pathfinder": ["Cartographer", "Chester"], "StatManager": ["StatManager.pak"]}
# Addon dosyalari bu depoya konmaz (.gitignore); her kullanici kendi addonlarini kendi bilgisayarinda tutar.

$AddonDiller = 'tr', 'en', 'ru'
function Get-AddonAyarYol { Join-Path $Cikti 'addon_ayar.json' }

# Donus: @{ tr = @{ Klasor = '...'; Kapali = @('...') }; en = ...; ru = ... }
function Get-AddonAyar {
    $j = $null; $yol = Get-AddonAyarYol
    if (Test-Path -LiteralPath $yol) { try { $j = [IO.File]::ReadAllText($yol) | ConvertFrom-Json } catch { Yaz-Gunluk "addon_ayar.json okunamadi: $($_.Exception.Message)" } }
    $ayar = [ordered]@{}
    foreach ($d in $AddonDiller) {
        $k = ''; $kapali = @()
        if ($j -and $j.PSObject.Properties[$d]) {
            $o = $j.$d
            if ($o.PSObject.Properties['klasor']) { $k = [string]$o.klasor }
            if ($o.PSObject.Properties['kapali']) { $kapali = @($o.kapali | ForEach-Object { [string]$_ } | Where-Object { $_ }) }
        }
        if (-not $k) {
            $k = Join-Path $Kok "addons-$d"
            # eski surum: Turkce addonlar addonlar\tr'deydi
            $eski = Join-Path $Kok 'addonlar\tr'
            if ($d -eq 'tr' -and (Test-Path -LiteralPath $eski) -and (Get-ChildItem -LiteralPath $eski -Force | Select-Object -First 1) -and
                -not ((Test-Path -LiteralPath $k) -and (Get-ChildItem -LiteralPath $k -Force | Select-Object -First 1))) { $k = $eski }
        }
        $ayar[$d] = @{ Klasor = $k; Kapali = $kapali }
    }
    $ayar
}

function Save-AddonAyar($ayar) {
    $o = [ordered]@{}
    foreach ($d in $AddonDiller) { $o[$d] = [ordered]@{ klasor = $ayar[$d].Klasor; kapali = @($ayar[$d].Kapali) } }
    Write-Metin (Get-AddonAyarYol) ($o | ConvertTo-Json -Depth 4)
}

# Bir dil klasorundeki addonlar (yerine.json haric), ada gore sirali
function Get-KlasorAddonlari($klasor) {
    if (-not $klasor -or -not (Test-Path -LiteralPath $klasor -PathType Container)) { return @() }
    @(Get-ChildItem -LiteralPath $klasor -Force | Where-Object { $_.Name -ne 'yerine.json' -and $_.Name -notlike '.*' -and $_.Name -ne 'desktop.ini' } | Sort-Object Name)
}

# Varsayilan dil klasorlerini olusturur (kullanicinin sectigi baska klasorlere dokunmaz)
function Initialize-AddonKlasorleri {
    $ayar = Get-AddonAyar
    foreach ($d in $AddonDiller) { if ($ayar[$d].Klasor -eq (Join-Path $Kok "addons-$d")) { New-Item -ItemType Directory -Force $ayar[$d].Klasor | Out-Null } }
}

# 260 karakterden uzun yollar: launcher derin bir klasordeyse (ornegin Indirilenler icinde ic ice) addon yedegi bu siniri asar.
# \\?\ onekiyle .NET islevleri siniri tanimaz; PowerShell'in Copy-Item/Remove-Item komutlari takilir.
function Get-UzunYol($yol) { if ($yol.StartsWith('\\')) { $yol } else { '\\?\' + [IO.Path]::GetFullPath($yol) } }

function Get-AddonOzet($yol) {
    if (Test-Path -LiteralPath $yol -PathType Leaf) { return Get-Ozet $yol }
    if (-not (Test-Path -LiteralPath $yol)) { return '' }
    $u = Get-UzunYol $yol; $sha = [Security.Cryptography.SHA256]::Create()
    $dosyalar = [IO.Directory]::GetFiles($u, '*', 'AllDirectories'); [Array]::Sort($dosyalar, [StringComparer]::OrdinalIgnoreCase)
    ($dosyalar | ForEach-Object { $_.Substring($u.Length) + ':' + [BitConverter]::ToString($sha.ComputeHash([IO.File]::ReadAllBytes($_))) }) -join ';'
}

function Remove-Addon($yol) {
    $u = Get-UzunYol $yol
    if ([IO.File]::Exists($u)) { [IO.File]::SetAttributes($u, 'Normal'); [IO.File]::Delete($u) }
    elseif ([IO.Directory]::Exists($u)) {
        foreach ($f in [IO.Directory]::GetFiles($u, '*', 'AllDirectories')) { [IO.File]::SetAttributes($f, 'Normal') }
        [IO.Directory]::Delete($u, $true)
    }
}

function Copy-Addon($kaynak, $hedef) {
    # kaynak ile hedef ayni yersa (dil klasoru oyunun Addons klasoru secilmisse) silip kopyalamak kaynagi yok eder
    if ([IO.Path]::GetFullPath($kaynak).TrimEnd('\') -ieq [IO.Path]::GetFullPath($hedef).TrimEnd('\')) { Yaz-Gunluk "addon kaynagi ile hedefi ayni, dokunulmadi: $hedef"; return }
    if (-not (Test-Path -LiteralPath $kaynak)) { Yaz-Gunluk "addon kaynagi yok, hedef silinmedi: $kaynak"; return }
    Remove-Addon $hedef
    $k = Get-UzunYol $kaynak; $h = Get-UzunYol $hedef
    if ([IO.File]::Exists($k)) { [IO.File]::Copy($k, $h, $true); return }
    [void][IO.Directory]::CreateDirectory($h)
    foreach ($d in [IO.Directory]::GetDirectories($k, '*', 'AllDirectories')) { [void][IO.Directory]::CreateDirectory($h + $d.Substring($k.Length)) }
    foreach ($f in [IO.Directory]::GetFiles($k, '*', 'AllDirectories')) { [IO.File]::Copy($f, $h + $f.Substring($k.Length), $true) }
}

# yerine.json: dil klasorundeki addon adi -> yerine gectigi oyun addon adlari. Bozuksa yok sayilir.
function Get-Yerine($trKlasor) {
    $sonuc = @{}; $yol = Join-Path $trKlasor 'yerine.json'
    if (-not (Test-Path -LiteralPath $yol)) { return $sonuc }
    try {
        $j = [IO.File]::ReadAllText($yol) | ConvertFrom-Json
        foreach ($p in $j.PSObject.Properties) { $sonuc[$p.Name] = @($p.Value | ForEach-Object { [string]$_ } | Where-Object { $_ -and $_ -notmatch '[\\/:]|\.\.' }) }
    } catch { Yaz-Gunluk "yerine.json okunamadi: $($_.Exception.Message)" }
    $sonuc
}

# Durum dosyasi: satir "oyundaki ad|var ya da yok|kurulan addon adi". var: oyunda vardi, yedekte.
function Read-AddonDurum($yol) {
    $d = [ordered]@{}
    if (Test-Path -LiteralPath $yol) {
        foreach ($s in [IO.File]::ReadAllLines($yol)) {
            $p = $s.Split('|'); if ($p.Count -lt 2 -or -not $p[0]) { continue }
            $d[$p[0]] = [pscustomobject]@{ Vardi = $p[1]; Tr = $(if ($p.Count -ge 3) { $p[2] } else { $p[0] }) }
        }
    }
    $d
}
function Write-AddonDurum($yol, $d) {
    if ($d.Count) { Write-Metin $yol (($d.Keys | ForEach-Object { "$_|$($d[$_].Vardi)|$($d[$_].Tr)" }) -join "`r`n") }
    elseif (Test-Path -LiteralPath $yol) { Remove-Item -LiteralPath $yol -Force }
}

# Donus: degisen addon sayisi
function Set-Addonlar($oyun, $dil) {
    $hedefKlasor = Join-Path $oyun 'data\Mods\Addons'
    $ayar = (Get-AddonAyar)[$dil]
    $trKlasor = $ayar.Klasor
    $yedekKlasor = Join-Path $Yedek 'addonlar_en'
    $durumYol = Join-Path $Yedek 'addon_durum.txt'
    if (-not (Test-Path -LiteralPath $hedefKlasor)) { return 0 }
    $durum = Read-AddonDurum $durumYol
    $degisen = 0
    # secilen dilin klasorundeki, pencerede isareti kaldirilmamis addonlar
    $trAddonlar = @(Get-KlasorAddonlari $trKlasor | Where-Object { $ayar.Kapali -notcontains $_.Name })
    if ($trKlasor -and -not (Test-Path -LiteralPath $trKlasor)) { Yaz-Gunluk "addon klasoru yok: $trKlasor" }
    $yerine = if ($trAddonlar.Count) { Get-Yerine $trKlasor } else { @{} }
    # her addon'un dokundugu oyun adlari: kendi adi + yerine gectikleri
    $dokunur = @{}
    foreach ($a in $trAddonlar) {
        # yerine.json'da ad .pak uzantisiyla ya da uzantisiz yazilabilir
        $liste = if ($yerine.ContainsKey($a.Name)) { $yerine[$a.Name] } elseif ($yerine.ContainsKey($a.BaseName)) { $yerine[$a.BaseName] } else { @() }
        $dokunur[$a.Name] = @(@($a.Name) + @($liste) | Where-Object { $_ } | Select-Object -Unique)
    }
    $gecerli = @($dokunur.Values | ForEach-Object { $_ })

    # artik gerekmeyenleri geri al (baska dilin kurduklari, klasorden cikarilanlar, isareti kaldirilanlar)
    foreach ($ad in @($durum.Keys)) {
        if ($gecerli -contains $ad -and $dokunur.ContainsKey($durum[$ad].Tr)) { continue }
        Restore-Addon $ad $durum[$ad].Vardi $hedefKlasor $yedekKlasor; $durum.Remove($ad); $degisen++
        Write-AddonDurum $durumYol $durum
    }
    foreach ($a in $trAddonlar) {
        foreach ($ad in $dokunur[$a.Name]) {
            if ($durum.Contains($ad)) { continue }
            $hedef = Join-Path $hedefKlasor $ad
            if (Test-Path -LiteralPath $hedef) {
                New-Item -ItemType Directory -Force $yedekKlasor | Out-Null
                Copy-Addon $hedef (Join-Path $yedekKlasor $ad); $vardi = 'var'
            } else { $vardi = 'yok' }
            # durum her adimda yazilir: yarida kesilirse yedek kaybolmaz
            $durum[$ad] = [pscustomobject]@{ Vardi = $vardi; Tr = $a.Name }; Write-AddonDurum $durumYol $durum
            if ($ad -ne $a.Name -and (Test-Path -LiteralPath $hedef)) { Remove-Addon $hedef; $degisen++; Yaz-Gunluk "oyundaki addon kaldirildi (yedekte): $ad" }
        }
        $hedef = Join-Path $hedefKlasor $a.Name
        if ((Get-AddonOzet $a.FullName) -ne (Get-AddonOzet $hedef)) { Copy-Addon $a.FullName $hedef; $degisen++; Yaz-Gunluk "addon kuruldu ($dil): $($a.Name)" }
    }
    Write-AddonDurum $durumYol $durum
    $degisen
}

function Restore-Addon($ad, $vardi, $hedefKlasor, $yedekKlasor) {
    $hedef = Join-Path $hedefKlasor $ad; $yedek = Join-Path $yedekKlasor $ad
    if ($vardi -eq 'var') {
        if (-not (Test-Path -LiteralPath $yedek)) { Yaz-Gunluk "addon yedegi yok, dokunulmadi: $ad"; return }
        Copy-Addon $yedek $hedef; Remove-Addon $yedek
    } elseif (Test-Path -LiteralPath $hedef) { Remove-Addon $hedef }
    Yaz-Gunluk "Oyunun addon'u geri kondu: $ad"
}

# ---- Addon ayarlari (data\Mods\Configs\<Addon>\user.cfg + .bak) dile gore ----
# Bazi addonlarin ayari oyun diline baglidir (ornek: CoolBuffs / BuffAnnounce'ta buff adlari). Dil degisirken eski dilin ayari
# yedek\ayarlar\<dil>\<Addon>\ klasorune alinir, yeni dilin kayitli ayari varsa geri konur; yoksa mevcut ayara dokunulmaz.
# Hangi addonlarin ayari izlenir: cikti\addon_ayar.json icinde "ayarlar": ["CoolBuffs","BuffAnnounce"] (varsayilan bu ikisi).
# Ayar dosyalari hesap bilgisi icerebilir: yalnizca yedek\ altinda durur, gunluge icerigi yazilmaz, depoya konmaz.
# Personal\user.cfg'ye dokunulmaz.
function Get-AyarAddonlari {
    $varsayilan = @('CoolBuffs', 'BuffAnnounce'); $yol = Get-AddonAyarYol
    if (Test-Path -LiteralPath $yol) {
        try {
            $j = [IO.File]::ReadAllText($yol) | ConvertFrom-Json
            if ($j.PSObject.Properties['ayarlar']) { return @($j.ayarlar | ForEach-Object { [string]$_ } | Where-Object { $_ -and $_ -notmatch '[\\/:]|\.\.' }) }
        } catch {}
    }
    $varsayilan
}

# Donus: degisen ayar dosyasi sayisi
function Set-AddonAyarlari($oyun, $dil) {
    $configs = Join-Path $oyun 'data\Mods\Configs'
    if (-not (Test-Path -LiteralPath $configs)) { return 0 }
    $durumYol = Join-Path $Yedek 'ayar_dil.txt'
    $onceki = if (Test-Path -LiteralPath $durumYol) { Read-Metin $durumYol } else { 'tr' }   # kayit yoksa su an gecerli ayar Turkcedir
    if ($onceki -notin $AddonDiller) { $onceki = 'tr' }
    if ($onceki -eq $dil) { Write-Metin $durumYol $dil; return 0 }
    $dosyalar = 'user.cfg', 'user.cfg.bak'
    $degisen = 0
    foreach ($ad in (Get-AyarAddonlari)) {
        $canli = Join-Path $configs $ad
        $eskiYedek = Join-Path $Yedek "ayarlar\$onceki\$ad"; $yeniYedek = Join-Path $Yedek "ayarlar\$dil\$ad"
        # 1) cikilan dilin ayarini sakla
        if (Test-Path -LiteralPath $canli) {
            New-Item -ItemType Directory -Force $eskiYedek | Out-Null
            foreach ($d in $dosyalar) { $k = Join-Path $canli $d; if (Test-Path -LiteralPath $k -PathType Leaf) { Copy-Item -LiteralPath $k -Destination (Join-Path $eskiYedek $d) -Force } }
        }
        # 2) girilen dilin kayitli ayari varsa koy
        if (Test-Path -LiteralPath (Join-Path $yeniYedek 'user.cfg') -PathType Leaf) {
            New-Item -ItemType Directory -Force $canli | Out-Null
            foreach ($d in $dosyalar) {
                $k = Join-Path $yeniYedek $d
                if (Test-Path -LiteralPath $k -PathType Leaf) { Copy-Item -LiteralPath $k -Destination (Join-Path $canli $d) -Force; $degisen++ }
            }
            Yaz-Gunluk "addon ayari ($dil) geri kondu: $ad"
        } else { Yaz-Gunluk "addon ayari ($dil) kayitli degil, dokunulmadi: $ad" }
    }
    Write-Metin $durumYol $dil
    $degisen
}
