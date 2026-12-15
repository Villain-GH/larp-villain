@echo off
rem One-step setup: game folder, DLSS/FSR download, shader cache, desktop shortcut. Safe to run again.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0bin\install.ps1" %*
pause
