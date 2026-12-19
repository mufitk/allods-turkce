@echo off
rem Cok dilli baslatici: once bu dosyayi calistir. Acilan pencerede dil secilir, "Addonlari kur" ile her dilin addon klasoru gosterilir.
powershell -NoProfile -ExecutionPolicy Bypass -WindowStyle Minimized -File "%~dp0src\Baslat.ps1" %*
