# Oyunu Turkce, Ingilizce ya da Rusca baslatir. Yontem HerasX'in Ingilizce yamasindaki gibidir: resmi dosya yerine konur,
# oyun Astrum Play veya VK Play ile acilir, giris ekrani yuklenince (AstralIsle) metin dosyasi degistirilir.
# Rusca: oyuna dokunulmaz, resmi dosya yerindeyse oyun dogrudan acilir.
# Secenekler: tr / en / ru (pencere acilmadan o dil), hazirla (yalnizca paketleri uret), guncellendi (ic kullanim).
. (Join-Path $PSScriptRoot 'Guncelle.ps1')
$Arayuz = $null
try {
    Write-Metin $Gunluk "Baslangic $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')`r`n"
    $surum = ([IO.File]::ReadAllText((Join-Path $Kok 'surum.json')) | ConvertFrom-Json).surum
    Write-Host @"
==============================================================
  ALLODS TURKCE - surum $surum
==============================================================
  Desteklenen baslaticilar: Astrum Play ve VK Play
  Ilk hazirlik bir iki dakika surer, sonraki acilislar hizlidir.
  Bu pencereyi kapatma, isi bitince kendisi kapanir.
  Kullanim ve sorun cozumleri: README.txt
==============================================================

"@ -ForegroundColor Cyan
    if (Test-OyunAcik) { throw 'Allods (AOgame) zaten acik. Oyunu kapatip yeniden calistir.' }
    [string[]]$secenek = @($args | Where-Object { $_ -in 'tr', 'en', 'ru', 'hazirla' })
    if ($args -notcontains 'guncellendi' -and (Update-Proje)) { & $PSCommandPath guncellendi @secenek; exit }

    # Dil: secenekte verildiyse o, yoksa pencereden. Son secim hatirlanir.
    $dilAyar = Join-Path $Cikti 'dil.txt'
    $dil = @($secenek | Where-Object { $_ -in 'tr', 'en', 'ru' })[0]
    if ($secenek -contains 'hazirla') { $dil = 'tr' }
    if (-not $dil) {
        try {
            . (Join-Path $PSScriptRoot 'Addonlar.ps1')
            . (Join-Path $PSScriptRoot 'Arayuz.ps1')
            $onceki = if (Test-Path -LiteralPath $dilAyar) { Read-Metin $dilAyar } else { 'tr' }
            $Arayuz = Show-Arayuz $surum $onceki
            $dil = Wait-Secim
            if ($dil -eq 'iptal') { exit }
        } catch {
            # pencere acilamazsa oyunu kendiliginden acma: hatayi goster ve dur (ayrinti gunlukte)
            Yaz-Gunluk "pencere acilamadi: $($_.Exception.Message)"; Yaz-Gunluk $_.ScriptStackTrace
            try { [void][System.Windows.Forms.MessageBox]::Show("Pencere acilamadi:`r`n$($_.Exception.Message)`r`n`r`nSatir: $($_.InvocationInfo.ScriptLineNumber) $($_.InvocationInfo.ScriptName)`r`n`r`nOyunu pencere olmadan Turkce acmak icin: Turkce Oyna.bat tr", 'Allods - hata', 'OK', 'Error') } catch {}
            exit
        }
    }
    Write-Metin $dilAyar $dil
    $dilAd = @{ tr = 'Turkce'; en = 'Ingilizce'; ru = 'Rusca' }[$dil]
    Soyle "Secilen dil: $dilAd"

    $oyun = Get-OyunKlasoru
    $metin = Join-Path $oyun 'data\Packs\Texts.pak'; $resmi = Join-Path $Yedek 'Texts.pak'
    $baslatici = Get-Baslatici
    Soyle "Oyunu acacak program: $($baslatici.Ad)"

    # Surum 11 ve oncesinden kalan addon dosyalari. Addon cevrilmisse yalnizca geri alma araci durur.
    $geriAl = @(Get-ChildItem -LiteralPath (Join-Path $Yedek 'addonlar') -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -notlike '*_geri' }).Count -gt 0
    $kalan = @('Turkce Addonlari Kur.bat', 'veri\addon_cevirileri.txt', 'addonlar\Universe.zip', 'addonlar\DemoShowCustomDD.zip', 'cikti\addon_secimi.txt', 'cikti\addonlar_turkce.txt', 'cikti\kurulan_addonlar.txt', 'Turkce Oyna.bat', 'Allods Trium Launcher.bat')
    if (-not $geriAl) { $kalan += 'Turkce Addonlari Geri Al.bat', 'src\Addon-Kur.ps1' }
    foreach ($d in $kalan) { $p = Join-Path $Kok $d; if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Force } }
    $p = Join-Path $Kok 'addonlar'; if ((Test-Path -LiteralPath $p) -and -not (Get-ChildItem -LiteralPath $p -Force)) { Remove-Item -LiteralPath $p }
    Import-Cekirdek

    # Masaustu kisayolu: AllodsTR. Eski "Allods Trium" kisayolu bu klasoru gosteriyorsa kaldirilir.
    try {
        $bat = Join-Path $Kok 'AllodsTR.bat'; $sh = New-Object -ComObject WScript.Shell; $masa = [Environment]::GetFolderPath('Desktop')
        $eski = Join-Path $masa 'Allods Trium.lnk'
        if ((Test-Path -LiteralPath $eski) -and $sh.CreateShortcut($eski).WorkingDirectory -eq $Kok) { Remove-Item -LiteralPath $eski -Force }
        $kisayol = $sh.CreateShortcut((Join-Path $masa 'AllodsTR.lnk'))
        if ($kisayol.TargetPath -ne $bat) {
            $kisayol.TargetPath = $bat; $kisayol.WorkingDirectory = $Kok
            $exe = Join-Path $oyun 'bin\AOgame.exe'
            if (Test-Path -LiteralPath $exe) { $kisayol.IconLocation = "$exe,0" }
            $kisayol.Save(); Soyle 'Masaustune "AllodsTR" kisayolu kondu.' Green
        }
    } catch { Soyle "Kisayol olusturulamadi: $($_.Exception.Message)" DarkYellow }

    # Resmi dosya: oyun guncellendiyse oyundaki yeni dosya yedegin yerini alir
    if ([AllodsPack]::IsOfficial($metin)) {
        if (-not (Test-Path -LiteralPath $resmi) -or (Get-Ozet $resmi) -ne (Get-Ozet $metin)) { Copy-Item -LiteralPath $metin -Destination $resmi -Force; Soyle 'Oyunun asil metin dosyasi (Texts.pak) yedeklendi.' }
    } elseif (-not (Test-Path -LiteralPath $resmi)) {
        throw 'Oyundaki metin dosyasi baska bir yamayla degistirilmis. Astrum Play / VK Play''de oyunun dosyalarini denetlet, sonra tekrar dene.'
    }

    # Dile gore addonlar: secilen dilin klasorundeki isaretli addonlar kurulur, baska dilinkiler kaldirilip oyunun asillari geri konur
    try {
        . (Join-Path $PSScriptRoot 'Addonlar.ps1')
        Initialize-AddonKlasorleri
        $n = Set-Addonlar $oyun $dil
        if ($n) { Soyle "Addonlar $dilAd icin duzenlendi ($n degisiklik)." }
        $n = Set-AddonAyarlari $oyun $dil
        if ($n) { Soyle "Addon ayarlari $dilAd icin degistirildi ($n dosya)." }
    } catch { Soyle "Addonlar degistirilemedi: $($_.Exception.Message)" DarkYellow }

    if ($dil -ne 'ru') {
        Update-Ingilizce
        & (Join-Path $PSScriptRoot 'Paket-Uret.ps1') -Resmi $resmi
        if ($secenek -contains 'hazirla') { Soyle 'Turkce ve Ingilizce metin paketleri hazir. Oyun baslatilmadi.' Green; exit }
        $icerik = [IO.File]::ReadAllBytes((Join-Path $Cikti $(if ($dil -eq 'en') { 'ingilizce.pak' } else { 'turkce.pak' })))
    }
    if ((Get-Ozet $metin) -ne (Get-Ozet $resmi)) { Copy-Item -LiteralPath $resmi -Destination $metin -Force; Soyle 'Oyunun asil metin dosyasi (Texts.pak) geri konuldu.' }

    Soyle "Oyun $($baslatici.Ad) ile baslatiliyor..."
    Start-Process $baslatici.Adres
    if ($dil -eq 'ru') { Soyle 'Oyun Rusca, degistirilmeden aciliyor. Iyi oyunlar!' Green; Bekle 4; if ($Arayuz) { $Arayuz.Close() }; exit }
    $son = (Get-Date).AddMinutes(15)
    while (-not (Test-OyunAcik)) { if ((Get-Date) -gt $son) { throw 'Oyun 15 dakikada baslamadi.' }; Bekle 0.1 }
    Soyle 'Giris ekrani bekleniyor, bu pencereyi kapatma...'
    [string[]]$adalar = Get-ChildItem -LiteralPath (Join-Path $oyun 'data\Packs') -Filter 'AstralIsle*.pak' -File | ForEach-Object { $_.FullName }
    $sorgu = $adalar.Count -gt 0 -and $null -ne [FileWatch]::Users($metin)
    Yaz-Gunluk "izlenen dosya: $($adalar.Count), sorgu: $sorgu"
    if (-not $sorgu) { Bekle 5 }
    $uygulandi = $false
    while (Test-OyunAcik) {
        if ($Arayuz) { Adim }
        [int[]]$surec = Get-Process -Name 'AOgame' -ErrorAction SilentlyContinue | ForEach-Object { $_.Id }
        if (-not $surec) { break }
        for ($i = 0; $i -lt 30 -and $sorgu -and -not ($hazir = [FileWatch]::UsedBy($adalar, $surec)); $i++) { Start-Sleep -Milliseconds 10 }
        if ($sorgu -and -not $hazir) { continue }
        # oyun dosyayi okumaya basladiysa dokunma: yuklenirken donabilir
        $son = (Get-Date).AddSeconds(5)
        while (-not $uygulandi -and (Get-Date) -lt $son -and -not [FileWatch]::UsedBy(@($metin), $surec)) {
            try { [FileWatch]::Overwrite($metin, $icerik); $uygulandi = $true } catch { Start-Sleep -Milliseconds 20 }
        }
        break
    }
    if (-not $uygulandi) { throw "$dilAd metin uygulanamadi. Oyunu kapatip yeniden dene." }
    Soyle "$dilAd metin uygulandi. Iyi oyunlar!" Green
    Bekle 4
    if ($Arayuz) { $Arayuz.Close() }
} catch {
    Write-Host ''; Soyle "HATA: $($_.Exception.Message)" Red; Yaz-Gunluk $_.ScriptStackTrace
    if ($Arayuz -and -not $Arayuz.IsDisposed) {
        [void][System.Windows.Forms.MessageBox]::Show($Arayuz, "$($_.Exception.Message)`r`n`r`nAyrinti: $Gunluk", 'Allods - hata', 'OK', 'Error')
        $Arayuz.Close()
    } elseif ($env:ATRIUM_EXE) {
        # AllodsTrium.exe: konsol gizli, hata pencereyle gosterilir
        Add-Type -AssemblyName System.Windows.Forms
        [void][System.Windows.Forms.MessageBox]::Show("$($_.Exception.Message)`r`n`r`nAyrinti: $Gunluk", 'Allods Trium - hata', 'OK', 'Error')
    } else { Write-Host "Ayrinti: $Gunluk"; Read-Host 'Kapatmak icin Enter' }
}
