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

# Gunluk ve konsol yazilari bilerek ASCII'dir; pencerede secili dile gore duzgun Turkce ya da Ingilizce gosterilir.
# Her satir: desen, Turkce, Ingilizce ($1, $2 desendeki gruplar). Eslesmeyen yazi oldugu gibi gosterilir.
$global:ATCeviri = @(
    ,@('^Allods Turkce guncel \(surum (\d+)\)\.?$', 'Launcher güncel (sürüm $1).', 'Launcher is up to date (version $1).')
    ,@('^Allods Turkce surum (\d+) indiriliyor', 'Launcher sürüm $1 indiriliyor…', 'Downloading launcher version $1…')
    ,@('^Allods Turkce surum (\d+) kuruldu \((\d+) dosya\)', 'Launcher sürüm $1 kuruldu ($2 dosya).', 'Launcher version $1 installed ($2 files).')
    ,@('^Allods Turkce guncellenemedi, eldeki surumle devam ediliyor: (.*)$', 'Launcher güncellenemedi, eldeki sürümle devam ediliyor: $1', 'Could not update the launcher, continuing with this version: $1')
    ,@('^HATA: (.*)$', 'Hata: $1', 'Error: $1')
    ,@('^Ingilizce kaynak metin \(HerasX\) guncel \(surum (.+)\)\.?$', 'İngilizce metin güncel (sürüm $1).', 'English text is up to date (version $1).')
    ,@('^Ingilizce kaynak metin \(HerasX\) guncellenemedi, eldeki kullaniliyor: (.*)$', 'İngilizce metin güncellenemedi, eldeki kullanılıyor.', 'Could not update the English text, using the current one.')
    ,@('^Ingilizce kaynak metin \(HerasX\) surum (.+) indiriliyor', 'İngilizce metin (sürüm $1) indiriliyor, yaklaşık 18 MB…', 'Downloading English text (version $1), about 18 MB…')
    ,@('^Kisayol olusturulamadi', 'Masaüstü kısayolu oluşturulamadı.', 'Could not create the desktop shortcut.')
    ,@('^Oyun (.+) ile baslatiliyor', 'Oyun $1 ile başlatılıyor…', 'Starting the game with $1…')
    ,@('^Oyunu acacak program: (.+)$', 'Oyunu açacak program: $1', 'Game launcher: $1')
    ,@('^Resmi Turkce metin \(Turk surumu (\d+)\) MY\.GAMES sunucusundan indiriliyor', 'Resmî Türkçe metin (Türk sürümü $1) indiriliyor, yaklaşık 34 MB…', 'Downloading official Turkish text (build $1), about 34 MB…')
    ,@('^Resmi Turkce metin indirilemedi', 'Resmî Türkçe metin indirilemedi.', 'Could not download the official Turkish text.')
    ,@('^Resmi Turkce metin yenilenemedi', 'Resmî Türkçe metin yenilenemedi, eldeki kullanılıyor.', 'Could not refresh the official Turkish text, using the current one.')
    ,@('^Secilen dil: Turkce$', 'Seçilen dil: Türkçe', 'Selected language: Turkish')
    ,@('^Secilen dil: Ingilizce$', 'Seçilen dil: İngilizce', 'Selected language: English')
    ,@('^Giris ekrani bekleniyor', 'Giriş ekranı bekleniyor, bu pencereyi kapatma…', 'Waiting for the login screen, do not close this window…')
    ,@('^Masaustune "AllodsTR" kisayolu kondu', 'Masaüstüne "AllodsTR" kısayolu kondu.', 'Desktop shortcut "AllodsTR" created.')
    ,@('^Oyunun asil metin dosyasi \(Texts\.pak\) geri konuldu', 'Oyunun asıl metin dosyası geri kondu.', 'The game''s original text file was restored.')
    ,@('^Oyunun asil metin dosyasi \(Texts\.pak\) yedeklendi', 'Oyunun asıl metin dosyası yedeklendi.', 'The game''s original text file was backed up.')
    ,@('^Turkce ve Ingilizce metin paketleri uretiliyor', 'Türkçe ve İngilizce metin paketleri hazırlanıyor (yaklaşık 1 dakika)…', 'Preparing the Turkish and English text packages (about 1 minute)…')
    ,@('^Turkce ve Ingilizce metin paketleri hazir', 'Türkçe ve İngilizce metin paketleri hazır.', 'Turkish and English text packages are ready.')
    ,@('^(\d+) / (\d+) satir Turkce$', 'Metin paketi hazır: $2 satırın $1 tanesi Türkçe.', 'Text package ready: $1 of $2 lines in Turkish.')
    ,@('^Turkce metin uygulandi\. Iyi oyunlar!$', 'Türkçe metin uygulandı. İyi oyunlar!', 'Turkish text applied. Have fun!')
    ,@('^Ingilizce metin uygulandi\. Iyi oyunlar!$', 'İngilizce metin uygulandı. İyi oyunlar!', 'English text applied. Have fun!')
    ,@('^(Turkce|Ingilizce) metin uygulanamadi', 'Metin uygulanamadı. Oyunu kapatıp yeniden dene.', 'Could not apply the text. Close the game and try again.')
    ,@('^Oyun 15 dakikada baslamadi', 'Oyun 15 dakikada başlamadı.', 'The game did not start within 15 minutes.')
    ,@('^Astrum Play veya VK Play bulunamadi', 'Astrum Play ya da VK Play bulunamadı. Birini kurup oyunu oradan bir kez aç, sonra tekrar dene.', 'Astrum Play or VK Play was not found. Install one, start the game from it once, then try again.')
    ,@('^Inen resmi Turkce metin taninmadi', 'İnen resmî Türkçe metin tanınmadı. Yeniden dene; düzelmezse GitHub sayfasından bildir.', 'The downloaded official Turkish text was not recognised. Try again; if it persists, report it on GitHub.')
    ,@('^Oyundaki metin dosyasi baska bir yamayla degistirilmis', 'Oyunun metin dosyası başka bir yamayla değiştirilmiş. Astrum Play / VK Play''de oyun dosyalarını denetlet, sonra tekrar dene.', 'The game''s text file was changed by another patch. Verify the game files in Astrum Play / VK Play, then try again.')
    ,@('^Ingilizce kaynak metin \(HerasX\) indirilemedi', 'İngilizce metin indirilemedi. İnternet bağlantını denetleyip yeniden dene.', 'Could not download the English text. Check your connection and try again.')
)
function Convert-Durum($m, $dil) {
    foreach ($c in $global:ATCeviri) { if ($m -match $c[0]) { return ($m -replace ('(?:' + $c[0] + ').*$'), $(if ($dil -eq 'en') { $c[2] } else { $c[1] })) } }
    $m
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
    $m = Convert-Durum ([string]$m).Trim() $Arayuz.Dil
    if ($null -eq $global:ATIlerleme) { $global:ATIlerleme = 0.0 }
    if ($Arayuz.Secim) { $global:ATIlerleme = [Math]::Min(0.95, $global:ATIlerleme + 0.09) }
    if ($m -match 'baslatiliyor') { $global:ATIlerleme = 1.0 }
    $Arayuz.Durum($m, $global:ATIlerleme)
}
