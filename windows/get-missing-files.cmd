@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0bin\get-missing-files.ps1" %*
pause
