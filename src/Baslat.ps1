# Oyunu Turkce baslatir. Yontem HerasX'in Ingilizce yamasindaki gibidir: resmi dosya yerine konur, oyun VK Play ile
# acilir, giris ekrani yuklenince (AstralIsle) metin dosyasi degistirilir.
. (Join-Path $PSScriptRoot 'Guncelle.ps1')
try {
    Write-Metin $Gunluk "Baslangic $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')`r`n"
    if (Test-OyunAcik) { throw 'Oyun zaten acik. Kapatip yeniden calistir.' }
    if ($args -notcontains 'guncellendi' -and (Update-Proje)) { & $PSCommandPath guncellendi; exit }

    $oyun = Get-OyunKlasoru
    $metin = Join-Path $oyun 'data\Packs\Texts.pak'; $resmi = Join-Path $Yedek 'Texts.pak'
    Import-Cekirdek

    # Masaustu kisayolu
    try {
        $bat = Join-Path $Kok 'Turkce Oyna.bat'
        $kisayol = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path ([Environment]::GetFolderPath('Desktop')) 'Allods Turkce.lnk'))
        if ($kisayol.TargetPath -ne $bat) {
            $kisayol.TargetPath = $bat; $kisayol.WorkingDirectory = $Kok
            $exe = Join-Path $oyun 'bin\AOgame.exe'; if (Test-Path -LiteralPath $exe) { $kisayol.IconLocation = "$exe,0" }
            $kisayol.Save(); Soyle 'Masaustune "Allods Turkce" kisayolu kondu.' Green
        }
    } catch { Soyle "Kisayol olusturulamadi: $($_.Exception.Message)" DarkYellow }

    # Resmi dosya: oyun guncellendiyse oyundaki yeni dosya yedegin yerini alir
    if ([AllodsPack]::IsOfficial($metin)) {
        if (-not (Test-Path -LiteralPath $resmi) -or (Get-Ozet $resmi) -ne (Get-Ozet $metin)) { Copy-Item -LiteralPath $metin -Destination $resmi -Force; Soyle 'Resmi metin dosyasi yedeklendi.' }
    } elseif (-not (Test-Path -LiteralPath $resmi)) {
        throw 'Oyundaki metin dosyasi baska bir yamayla degistirilmis. VK Play''de "Dosyalari denetle"yi calistir, sonra tekrar dene.'
    }

    Update-Ingilizce
    & (Join-Path $PSScriptRoot 'Paket-Uret.ps1') -Resmi $resmi
    if (Test-Path -LiteralPath (Join-Path $Cikti 'addonlar_turkce.txt')) {
        try { & (Join-Path $PSScriptRoot 'Addon-Kur.ps1') } catch { Soyle "Addonlar guncellenemedi: $($_.Exception.Message)" DarkYellow }
    }
    if ($args -contains 'hazirla') { Soyle 'Hazir. Oyun baslatilmadi.' Green; exit }
    $icerik = [IO.File]::ReadAllBytes((Join-Path $Cikti 'turkce.pak'))
    if ((Get-Ozet $metin) -ne (Get-Ozet $resmi)) { Copy-Item -LiteralPath $resmi -Destination $metin -Force; Soyle 'Resmi metin dosyasi geri konuldu.' }

    Soyle 'Oyun VK Play ile baslatiliyor...'
    Start-Process 'mailrugames://play/0.359'
    $son = (Get-Date).AddMinutes(15)
    while (-not (Test-OyunAcik)) { if ((Get-Date) -gt $son) { throw 'Oyun 15 dakikada baslamadi.' }; Start-Sleep -Milliseconds 100 }
    Soyle 'Giris ekrani bekleniyor, bu pencereyi kapatma...'
    [string[]]$adalar = Get-ChildItem -LiteralPath (Join-Path $oyun 'data\Packs') -Filter 'AstralIsle*.pak' -File | ForEach-Object { $_.FullName }
    $sorgu = $adalar.Count -gt 0 -and $null -ne [FileWatch]::Users($metin)
    Yaz-Gunluk "izlenen dosya: $($adalar.Count), sorgu: $sorgu"
    if (-not $sorgu) { Start-Sleep -Seconds 5 }
    $uygulandi = $false
    while (Test-OyunAcik) {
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
    if (-not $uygulandi) { throw 'Turkce metin uygulanamadi. Oyunu kapatip yeniden dene.' }
    Soyle 'Turkce metin uygulandi. Iyi oyunlar!' Green
    Start-Sleep -Seconds 4
} catch {
    Write-Host ''; Soyle "HATA: $($_.Exception.Message)" Red; Yaz-Gunluk $_.ScriptStackTrace
    Write-Host "Ayrinti: $Gunluk"; Read-Host 'Kapatmak icin Enter'
}
