@echo off
setlocal EnableExtensions
title Explorer Restart
chcp 65001 >nul 2>&1

echo ============================================
echo    Explorer Restart
echo ============================================
echo.
echo This will:
echo  1. Restart explorer.exe
echo  2. Clear icon cache files
echo  3. Clear thumbnail cache files
echo.
echo Save your work in File Explorer windows before continuing.
echo.

net session >nul 2>&1
if %errorLevel% neq 0 (
    echo [i] Not running as Administrator. Cache cleanup may be incomplete.
    echo.
)

choice /C YN /N /M "Continue? (Y/N): "
if errorlevel 2 (
    echo Cancelled.
    exit /b 0
)

echo.
echo [1/4] Stopping Windows Explorer...
taskkill /f /im explorer.exe >nul 2>&1
timeout /t 1 /nobreak >nul

echo [2/4] Clearing icon cache...
del /f /q /a "%LocalAppData%\IconCache.db" >nul 2>&1
del /f /q /a "%LocalAppData%\Microsoft\Windows\Explorer\iconcache*" >nul 2>&1

echo [3/4] Clearing thumbnail cache...
del /f /q /a "%LocalAppData%\Microsoft\Windows\Explorer\thumbcache_*.db" >nul 2>&1

echo [4/4] Starting Windows Explorer...
start "" explorer.exe

echo.
echo ============================================
echo    Done
echo ============================================
echo.
echo If icons or thumbnails still look wrong, sign out and sign back in.
echo.
pause
exit /b 0
