@echo off
setlocal EnableExtensions EnableDelayedExpansion
title System Cleanup
chcp 65001 >nul 2>&1

set "SCRIPT_BACKUP_TARGETS=files"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0assets\common_backup.ps1" -ScriptName "%~nx0" -Targets %SCRIPT_BACKUP_TARGETS%
if errorlevel 1 (
    echo [!] Backup guard failed.
    choice /C YN /N /M "Continue without backup? (Y/N): "
    if errorlevel 2 exit /b 1
)

echo ============================================
echo    Windows System Cleanup
echo ============================================
echo.

:: Check for admin privileges
net session >nul 2>&1
if %errorLevel% neq 0 (
    echo ERROR: This script requires administrator privileges.
    echo Please run as administrator.
    pause
    exit /b 1
)

:: Measure starting disk space
for /f "tokens=3" %%a in ('dir /-c "%SystemDrive%\" 2^>nul ^| findstr /C:"bytes free"') do set "SPACE_BEFORE=%%a"

echo Select cleanup scope:
echo.
echo   [1] Standard  - Temp files, prefetch, update cache, recycle bin,
echo                    browser cache, error reports
echo.
echo   [2] Extended  - Standard + delivery optimization, old logs,
echo                    memory dumps, installer cache, font cache
echo.
echo   [3] Cancel
echo.
choice /C 123 /N /M "Your choice (1/2/3): "
set "SCOPE=%errorlevel%"

if "%SCOPE%"=="3" (
    echo Cancelled.
    pause
    exit /b 0
)

echo.
echo Starting cleanup...
echo.

set "STEP=0"
if "%SCOPE%"=="1" set "TOTAL=7"
if "%SCOPE%"=="2" set "TOTAL=13"

:: ============================================
:: Standard Cleanup
:: ============================================

:: 1 - User Temp
set /a STEP+=1
echo [!STEP!/!TOTAL!] Cleaning user temp folder...
del /q /f /s "%TEMP%\*" >nul 2>&1
for /d %%p in ("%TEMP%\*") do rd /s /q "%%p" 2>nul
echo   Done.

:: 2 - System Temp
set /a STEP+=1
echo [!STEP!/!TOTAL!] Cleaning system temp folder...
del /q /f /s "C:\Windows\Temp\*" >nul 2>&1
for /d %%p in ("C:\Windows\Temp\*") do rd /s /q "%%p" 2>nul
echo   Done.

:: 3 - Prefetch
set /a STEP+=1
echo [!STEP!/!TOTAL!] Cleaning prefetch...
del /q /f /s "C:\Windows\Prefetch\*" >nul 2>&1
echo   Done.

:: 4 - Windows Update Cache
set /a STEP+=1
echo [!STEP!/!TOTAL!] Cleaning Windows Update cache...
net stop wuauserv >nul 2>&1
net stop bits >nul 2>&1
del /q /f /s "C:\Windows\SoftwareDistribution\Download\*" >nul 2>&1
for /d %%p in ("C:\Windows\SoftwareDistribution\Download\*") do rd /s /q "%%p" 2>nul
net start bits >nul 2>&1
net start wuauserv >nul 2>&1
echo   Done.

:: 5 - Recycle Bin
set /a STEP+=1
echo [!STEP!/!TOTAL!] Emptying Recycle Bin...
rd /s /q "%SystemDrive%\$Recycle.bin" 2>nul
echo   Done.

:: 6 - Browser Caches (all Chromium profiles + Firefox)
set /a STEP+=1
echo [!STEP!/!TOTAL!] Cleaning browser caches...
:: Chrome
for /d %%P in ("%LOCALAPPDATA%\Google\Chrome\User Data\*") do (
    rd /s /q "%%P\Cache" 2>nul
    rd /s /q "%%P\Code Cache" 2>nul
    rd /s /q "%%P\GPUCache" 2>nul
)
:: Edge
for /d %%P in ("%LOCALAPPDATA%\Microsoft\Edge\User Data\*") do (
    rd /s /q "%%P\Cache" 2>nul
    rd /s /q "%%P\Code Cache" 2>nul
    rd /s /q "%%P\GPUCache" 2>nul
)
:: Brave
for /d %%P in ("%LOCALAPPDATA%\BraveSoftware\Brave-Browser\User Data\*") do (
    rd /s /q "%%P\Cache" 2>nul
    rd /s /q "%%P\Code Cache" 2>nul
    rd /s /q "%%P\GPUCache" 2>nul
)
:: Firefox
for /d %%P in ("%APPDATA%\Mozilla\Firefox\Profiles\*") do (
    rd /s /q "%%P\cache2" 2>nul
    rd /s /q "%%P\startupCache" 2>nul
)
:: Opera
rd /s /q "%APPDATA%\Opera Software\Opera Stable\Cache" 2>nul
:: Vivaldi
for /d %%P in ("%LOCALAPPDATA%\Vivaldi\User Data\*") do (
    rd /s /q "%%P\Cache" 2>nul
    rd /s /q "%%P\Code Cache" 2>nul
)
echo   Done.

:: 7 - Windows Error Reports
set /a STEP+=1
echo [!STEP!/!TOTAL!] Cleaning Windows Error Reports...
del /q /f /s "C:\ProgramData\Microsoft\Windows\WER\ReportQueue\*" >nul 2>&1
for /d %%p in ("C:\ProgramData\Microsoft\Windows\WER\ReportQueue\*") do rd /s /q "%%p" 2>nul
del /q /f /s "C:\ProgramData\Microsoft\Windows\WER\ReportArchive\*" >nul 2>&1
for /d %%p in ("C:\ProgramData\Microsoft\Windows\WER\ReportArchive\*") do rd /s /q "%%p" 2>nul
echo   Done.

if "%SCOPE%"=="1" goto :summary

:: ============================================
:: Extended Cleanup
:: ============================================

:: 8 - Delivery Optimization
set /a STEP+=1
echo [!STEP!/!TOTAL!] Cleaning Delivery Optimization cache...
net stop DoSvc >nul 2>&1
del /q /f /s "%SystemDrive%\Windows\SoftwareDistribution\DeliveryOptimization\*" >nul 2>&1
net start DoSvc >nul 2>&1
echo   Done.

:: 9 - Old log files
set /a STEP+=1
echo [!STEP!/!TOTAL!] Cleaning old log files...
del /q /f /s "C:\Windows\Logs\CBS\*.log" >nul 2>&1
del /q /f /s "C:\Windows\Logs\DISM\*.log" >nul 2>&1
del /q /f "C:\Windows\Panther\*.log" >nul 2>&1
del /q /f "C:\Windows\inf\setupapi*.log" >nul 2>&1
echo   Done.

:: 10 - Memory dump files
set /a STEP+=1
echo [!STEP!/!TOTAL!] Cleaning memory dump files...
del /q /f "C:\Windows\MEMORY.DMP" 2>nul
del /q /f /s "C:\Windows\Minidump\*" >nul 2>&1
del /q /f "%LOCALAPPDATA%\CrashDumps\*" 2>nul
echo   Done.

:: 11 - Installer patch cache
set /a STEP+=1
echo [!STEP!/!TOTAL!] Cleaning installer patch cache...
rd /s /q "C:\Windows\Installer\$PatchCache$" 2>nul
echo   Done.

:: 12 - Font cache
set /a STEP+=1
echo [!STEP!/!TOTAL!] Rebuilding font cache...
net stop FontCache >nul 2>&1
del /f /q "C:\Windows\ServiceProfiles\LocalService\AppData\Local\FontCache\*.dat" 2>nul
del /f /q "C:\Windows\ServiceProfiles\LocalService\AppData\Local\FontCache\Fonts\*.dat" 2>nul
net start FontCache >nul 2>&1
echo   Done.

:: 13 - Thumbnail and icon cache
set /a STEP+=1
echo [!STEP!/!TOTAL!] Clearing thumbnail and icon cache...
del /F /S /Q /A "%LOCALAPPDATA%\Microsoft\Windows\Explorer\thumbcache_*.db" >nul 2>&1
del /F /S /Q /A "%LOCALAPPDATA%\Microsoft\Windows\Explorer\iconcache_*.db" >nul 2>&1
echo   Done.

:: ============================================
:summary
:: ============================================

:: Measure free space after
for /f "tokens=3" %%a in ('dir /-c "%SystemDrive%\" 2^>nul ^| findstr /C:"bytes free"') do set "SPACE_AFTER=%%a"

:: Calculate freed space
for /f %%r in ('powershell -NoProfile -Command "try { $freed = [int64]'%SPACE_AFTER%' - [int64]'%SPACE_BEFORE%'; if ($freed -gt 1GB) { '{0:N2}_GB' -f ($freed/1GB) } elseif ($freed -gt 1MB) { '{0:N1}_MB' -f ($freed/1MB) } elseif ($freed -gt 0) { '{0:N0}_KB' -f ($freed/1KB) } else { 'unknown' } } catch { 'unknown' }" 2^>nul') do set "FREED=%%r"
set "FREED=%FREED:_= %"

echo.
echo ============================================
echo    Cleanup Complete!
echo ============================================
echo.
if "%SCOPE%"=="1" echo   Mode: Standard
if "%SCOPE%"=="2" echo   Mode: Extended
echo   Steps completed: !STEP!
if defined FREED (
    echo   Space freed: %FREED%
)
echo.
echo You may need to restart your computer for all
echo changes to take effect.
echo.
pause
exit /b 0
