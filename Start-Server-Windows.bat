@echo off
title Tamu-FastCheck Versi 2 - Local Event Server (HTTP)
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0server_windows.ps1"
pause
