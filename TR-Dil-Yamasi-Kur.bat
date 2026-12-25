@echo off
setlocal
title TR Dil Yamasi Araci - Kurulum
rem Kurulum dosyasini projenin GitHub surum sayfasindan indirir, SHA-256 ozetini denetler ve acar.
rem Kaynak: https://github.com/mufitk/allods-turkce

set "SURUM=0.3.4"
set "OZET=85ef8f30ec4b7055432e37de509a80be6a94afe9dde7290039eb561cbab83d44"
set "DOSYA=TR-Dil-Yamasi-Araci_%SURUM%_x64-setup.exe"
set "ADRES=https://github.com/mufitk/allods-turkce/releases/download/tr-dil-yamasi-v%SURUM%/%DOSYA%"
set "HEDEF=%TEMP%\%DOSYA%"

echo.
echo  TR Dil Yamasi Araci %SURUM% indiriliyor (yaklasik 5 MB)...
echo  %ADRES%
echo.
"%SystemRoot%\System32\curl.exe" -fL --retry 2 --connect-timeout 20 -o "%HEDEF%" "%ADRES%"
if errorlevel 1 goto indirilemedi

"%SystemRoot%\System32\certutil.exe" -hashfile "%HEDEF%" SHA256 | "%SystemRoot%\System32\findstr.exe" /i /x "%OZET%" >nul
if errorlevel 1 goto bozuk

echo.
echo  Dosya dogrulandi, kurulum aciliyor.
"%HEDEF%"
del "%HEDEF%" >nul 2>&1
exit /b 0

:indirilemedi
del "%HEDEF%" >nul 2>&1
echo.
echo  Indirilemedi. Internet baglantini denetleyip yeniden dene.
pause
exit /b 1

:bozuk
del "%HEDEF%" >nul 2>&1
echo.
echo  Inen dosya beklenen dosya degil, silindi ve calistirilmadi. Yeniden dene.
pause
exit /b 2
