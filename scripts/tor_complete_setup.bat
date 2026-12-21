@echo off
setlocal EnableExtensions
title Tor Browser Setup / OPSEC Guide
chcp 65001 >nul 2>&1

:menu
cls
echo ============================================
echo    Tor Browser Setup / OPSEC Guide
echo ============================================
echo.
echo [1] Guided Tor Browser install (opens torproject.org)
echo [2] OPSEC checklist
echo [3] Open connection verification sites
echo [4] Exit
echo.
choice /C 1234 /N /M "Select option: "
if errorlevel 4 exit /b 0
if errorlevel 3 goto :verify
if errorlevel 2 goto :opsec
goto :install

:install
cls
echo ============================================
echo    Guided Tor Browser Install
echo ============================================
echo.
set "TOR_DIR=%USERPROFILE%\TorBrowser"
if not exist "%TOR_DIR%" mkdir "%TOR_DIR%"
echo Download folder: %TOR_DIR%
echo.
echo 1) Download the official Windows Tor Browser from torproject.org
echo 2) Verify the download if possible (signature/checksum on the site)
echo 3) Run the installer and install to: %TOR_DIR%\Browser
echo.
choice /C YN /N /M "Open official download page now? (Y/N): "
if not errorlevel 2 start "" "https://www.torproject.org/download/"
echo.
echo After installation, launch Tor Browser and set Security Level to "Safer" or "Safest".
echo.
pause
goto :menu

:opsec
cls
echo ============================================
echo    OPSEC Checklist (summary)
echo ============================================
echo.
echo - Download Tor Browser only from official sources.
echo - Keep Tor Browser updated.
echo - Do not mix personal accounts/identities with sensitive browsing.
echo - Do not install extra browser extensions.
echo - Avoid downloading/opening untrusted files while connected.
echo - Use HTTPS; prefer .onion sites only when you trust the address source.
echo - Understand your threat model; Tor is not a guarantee of anonymity.
echo.
echo For authoritative guidance, read Tor Project support docs.
echo.
choice /C YN /N /M "Open Tor Project support page? (Y/N): "
if not errorlevel 2 start "" "https://support.torproject.org/"
echo.
pause
goto :menu

:verify
cls
echo ============================================
echo    Connection Verification
echo ============================================
echo.
echo These sites can help verify Tor connectivity/leaks from inside Tor Browser.
echo.
choice /C YN /N /M "Open check.torproject.org? (Y/N): "
if not errorlevel 2 start "" "https://check.torproject.org/"
choice /C YN /N /M "Open browserleaks.com? (Y/N): "
if not errorlevel 2 start "" "https://browserleaks.com/"
echo.
pause
goto :menu
