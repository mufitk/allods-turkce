@echo off
powershell -NoProfile -ExecutionPolicy Bypass -WindowStyle Minimized -File "%~dp0src\Baslat.ps1" %*
