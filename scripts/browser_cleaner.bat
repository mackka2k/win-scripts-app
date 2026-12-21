@echo off
setlocal EnableExtensions EnableDelayedExpansion
title Browser Cleaner
chcp 65001 >nul 2>&1

set "SCRIPT_BACKUP_TARGETS=files"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0assets\common_backup.ps1" -ScriptName "%~nx0" -Targets %SCRIPT_BACKUP_TARGETS%
if errorlevel 1 (
    echo [!] Backup guard failed.
    choice /C YN /N /M "Continue without backup? (Y/N): "
    if errorlevel 2 exit /b 1
)

echo ============================================
echo    Browser History Cleaner
echo ============================================
echo.

:: Check for admin privileges
net session >nul 2>&1
if %errorLevel% neq 0 (
    echo [!] WARNING: Running without administrator privileges.
    echo     Some browser data may not be accessible.
    echo.
)

:: ---- Cleaning Mode Selection ----
echo Select cleaning mode:
echo.
echo   [1] Safe Clean    - Cache, history, form data, search data
echo                       (keeps bookmarks, extensions, cookies/sessions)
echo.
echo   [2] Full Clean    - Everything: cache, history, cookies, bookmarks,
echo                       extensions, form data, favicons, and more
echo.
echo   [3] Custom        - Choose exactly what to remove
echo.
choice /C 123 /N /M "Your choice (1/2/3): "
set "MODE=%errorlevel%"

:: Default flags
set "CLEAN_CACHE=0"
set "CLEAN_HISTORY=0"
set "CLEAN_COOKIES=0"
set "CLEAN_FORMDATA=0"
set "CLEAN_BOOKMARKS=0"
set "CLEAN_EXTENSIONS=0"

if "%MODE%"=="1" (
    set "CLEAN_CACHE=1"
    set "CLEAN_HISTORY=1"
    set "CLEAN_FORMDATA=1"
)
if "%MODE%"=="2" (
    set "CLEAN_CACHE=1"
    set "CLEAN_HISTORY=1"
    set "CLEAN_COOKIES=1"
    set "CLEAN_FORMDATA=1"
    set "CLEAN_BOOKMARKS=1"
    set "CLEAN_EXTENSIONS=1"
)
if "%MODE%"=="3" (
    echo.
    choice /C YN /N /M "  Clean cache?              (Y/N): "
    if !errorlevel!==1 set "CLEAN_CACHE=1"
    choice /C YN /N /M "  Clean history?            (Y/N): "
    if !errorlevel!==1 set "CLEAN_HISTORY=1"
    choice /C YN /N /M "  Clean cookies/sessions?   (Y/N): "
    if !errorlevel!==1 set "CLEAN_COOKIES=1"
    choice /C YN /N /M "  Clean form/autofill data? (Y/N): "
    if !errorlevel!==1 set "CLEAN_FORMDATA=1"
    choice /C YN /N /M "  Delete bookmarks?         (Y/N): "
    if !errorlevel!==1 set "CLEAN_BOOKMARKS=1"
    choice /C YN /N /M "  Remove extensions?        (Y/N): "
    if !errorlevel!==1 set "CLEAN_EXTENSIONS=1"
)

:: Show what will be cleaned
echo.
echo Will clean:
if "%CLEAN_CACHE%"=="1"      echo   [x] Cache files
if "%CLEAN_HISTORY%"=="1"    echo   [x] Browsing history ^& search data
if "%CLEAN_COOKIES%"=="1"    echo   [x] Cookies ^& sessions
if "%CLEAN_FORMDATA%"=="1"   echo   [x] Form ^& autofill data
if "%CLEAN_BOOKMARKS%"=="1"  echo   [x] Bookmarks
if "%CLEAN_EXTENSIONS%"=="1" echo   [x] Extensions
echo.
echo Browsers: Chrome, Edge, Firefox, Opera, Brave, Vivaldi
echo.
choice /C YN /N /M "Proceed? (Y/N): "
if errorlevel 2 (
    echo Cancelled.
    pause
    exit /b 0
)

:: ---- Measure starting disk space ----
for /f "tokens=3" %%a in ('dir /-c "%LOCALAPPDATA%" 2^>nul ^| findstr /C:"bytes free"') do set "SPACE_BEFORE=%%a"

:: ---- Close browsers gracefully, then force ----
echo.
echo [1/7] Closing browsers...

:: Try graceful WM_CLOSE first (via taskkill without /F)
for %%b in (chrome.exe msedge.exe firefox.exe opera.exe brave.exe vivaldi.exe) do (
    tasklist /FI "IMAGENAME eq %%b" 2>nul | findstr /I "%%b" >nul 2>&1
    if !errorlevel!==0 (
        taskkill /IM %%b >nul 2>&1
    )
)
:: Brief pause to let browsers save state
timeout /t 2 /nobreak >nul

:: Now force-kill any stragglers
for %%b in (chrome.exe msedge.exe firefox.exe opera.exe brave.exe vivaldi.exe) do (
    taskkill /F /IM %%b >nul 2>&1
)
echo   Done.

:: =============================================
:: Subroutine-style cleaning per Chromium browser
:: =============================================

:: ---- Chrome ----
echo [2/7] Cleaning Google Chrome...
set "FOUND_CHROME=0"
for /d %%P in ("%LOCALAPPDATA%\Google\Chrome\User Data\*") do (
    if exist "%%P\History" (
        set "FOUND_CHROME=1"
        call :CleanChromiumProfile "%%P" "Chrome"
    )
)
if "%FOUND_CHROME%"=="0" echo   (not installed or no profiles found)
echo   Done.

:: ---- Edge ----
echo [3/7] Cleaning Microsoft Edge...
set "FOUND_EDGE=0"
for /d %%P in ("%LOCALAPPDATA%\Microsoft\Edge\User Data\*") do (
    if exist "%%P\History" (
        set "FOUND_EDGE=1"
        call :CleanChromiumProfile "%%P" "Edge"
    )
)
if "%FOUND_EDGE%"=="0" echo   (not installed or no profiles found)
echo   Done.

:: ---- Brave ----
echo [4/7] Cleaning Brave...
set "FOUND_BRAVE=0"
for /d %%P in ("%LOCALAPPDATA%\BraveSoftware\Brave-Browser\User Data\*") do (
    if exist "%%P\History" (
        set "FOUND_BRAVE=1"
        call :CleanChromiumProfile "%%P" "Brave"
    )
)
if "%FOUND_BRAVE%"=="0" echo   (not installed or no profiles found)
echo   Done.

:: ---- Opera ----
echo [5/7] Cleaning Opera...
set "FOUND_OPERA=0"
:: Opera stores profiles directly in the Stable folder
if exist "%APPDATA%\Opera Software\Opera Stable\History" (
    set "FOUND_OPERA=1"
    call :CleanChromiumProfile "%APPDATA%\Opera Software\Opera Stable" "Opera"
)
:: Also check Opera GX
if exist "%APPDATA%\Opera Software\Opera GX Stable\History" (
    set "FOUND_OPERA=1"
    call :CleanChromiumProfile "%APPDATA%\Opera Software\Opera GX Stable" "Opera GX"
)
if "%FOUND_OPERA%"=="0" echo   (not installed or no profiles found)
echo   Done.

:: ---- Vivaldi ----
echo [6/7] Cleaning Vivaldi...
set "FOUND_VIVALDI=0"
for /d %%P in ("%LOCALAPPDATA%\Vivaldi\User Data\*") do (
    if exist "%%P\History" (
        set "FOUND_VIVALDI=1"
        call :CleanChromiumProfile "%%P" "Vivaldi"
    )
)
if "%FOUND_VIVALDI%"=="0" echo   (not installed or no profiles found)
echo   Done.

:: ---- Firefox (non-Chromium, separate logic) ----
echo [7/7] Cleaning Mozilla Firefox...
set "FOUND_FIREFOX=0"
for /d %%x in ("%APPDATA%\Mozilla\Firefox\Profiles\*") do (
    set "FOUND_FIREFOX=1"
    echo   Cleaning profile: %%~nxx

    if "%CLEAN_CACHE%"=="1" (
        rd /s /q "%%x\cache2" 2>nul
        rd /s /q "%%x\startupCache" 2>nul
        rd /s /q "%%x\thumbnails" 2>nul
    )
    if "%CLEAN_HISTORY%"=="1" (
        del /q /f "%%x\places.sqlite" 2>nul
        del /q /f "%%x\places.sqlite-wal" 2>nul
        del /q /f "%%x\places.sqlite-shm" 2>nul
        del /q /f "%%x\search.json.mozlz4" 2>nul
        del /q /f "%%x\downloads.json" 2>nul
    )
    if "%CLEAN_COOKIES%"=="1" (
        del /q /f "%%x\cookies.sqlite" 2>nul
        del /q /f "%%x\cookies.sqlite-wal" 2>nul
        del /q /f "%%x\cookies.sqlite-shm" 2>nul
    )
    if "%CLEAN_FORMDATA%"=="1" (
        del /q /f "%%x\formhistory.sqlite" 2>nul
        del /q /f "%%x\formhistory.sqlite-wal" 2>nul
        del /q /f "%%x\formhistory.sqlite-shm" 2>nul
    )
    if "%CLEAN_EXTENSIONS%"=="1" (
        rd /s /q "%%x\extensions" 2>nul
        del /q /f "%%x\extensions.json" 2>nul
        del /q /f "%%x\extension-preferences.json" 2>nul
    )
    if "%CLEAN_BOOKMARKS%"=="1" (
        :: Firefox bookmarks are stored in places.sqlite (already deleted with history)
        rd /s /q "%%x\bookmarkbackups" 2>nul
    )
)
if "%FOUND_FIREFOX%"=="0" echo   (not installed or no profiles found)
echo   Done.

:: ---- Calculate freed space ----
for /f "tokens=3" %%a in ('dir /-c "%LOCALAPPDATA%" 2^>nul ^| findstr /C:"bytes free"') do set "SPACE_AFTER=%%a"

:: Use PowerShell for big-number subtraction and formatting
for /f %%r in ('powershell -NoProfile -Command "try { $freed = [int64]'%SPACE_AFTER%' - [int64]'%SPACE_BEFORE%'; if ($freed -gt 1GB) { '{0:N2} GB' -f ($freed/1GB) } elseif ($freed -gt 1MB) { '{0:N1} MB' -f ($freed/1MB) } elseif ($freed -gt 0) { '{0:N0} KB' -f ($freed/1KB) } else { 'unknown' } } catch { 'unknown' }" 2^>nul') do set "FREED=%%r"

echo.
echo ============================================
echo    Browser Cleaning Complete!
echo ============================================
echo.
echo Cleaned:
if "%CLEAN_CACHE%"=="1"      echo   [x] Cache files
if "%CLEAN_HISTORY%"=="1"    echo   [x] Browsing history ^& search data
if "%CLEAN_COOKIES%"=="1"    echo   [x] Cookies ^& sessions
if "%CLEAN_FORMDATA%"=="1"   echo   [x] Form ^& autofill data
if "%CLEAN_BOOKMARKS%"=="1"  echo   [x] Bookmarks
if "%CLEAN_EXTENSIONS%"=="1" echo   [x] Extensions
echo.
if defined FREED (
    echo Approximate space freed: %FREED%
    echo.
)
echo NOTE: Search engine autocomplete suggestions are provided
echo by the search engine itself and cannot be cleared locally.
echo.
pause
exit /b 0

:: =============================================
:: :CleanChromiumProfile  <ProfilePath>  <BrowserName>
::   Cleans a single Chromium-based browser profile
::   Respects the CLEAN_* flags set above
:: =============================================
:CleanChromiumProfile
set "PP=%~1"
set "BN=%~2"

:: Get profile folder name for display
for %%F in ("%PP%") do set "PROFILE_NAME=%%~nxF"
echo   Cleaning %BN% profile: %PROFILE_NAME%

:: -- Cache --
if "%CLEAN_CACHE%"=="1" (
    rd /s /q "%PP%\Cache" 2>nul
    rd /s /q "%PP%\Code Cache" 2>nul
    rd /s /q "%PP%\GPUCache" 2>nul
    rd /s /q "%PP%\Service Worker" 2>nul
    rd /s /q "%PP%\DawnCache" 2>nul
    rd /s /q "%PP%\GrShaderCache" 2>nul
    rd /s /q "%PP%\ShaderCache" 2>nul
    rd /s /q "%PP%\Storage\ext" 2>nul
    del /q /f "%PP%\Favicons" 2>nul
    del /q /f "%PP%\Favicons-journal" 2>nul
    del /q /f "%PP%\Network Action Predictor" 2>nul
    del /q /f "%PP%\Network Action Predictor-journal" 2>nul
    del /q /f "%PP%\QuotaManager" 2>nul
    del /q /f "%PP%\QuotaManager-journal" 2>nul
    del /q /f "%PP%\Origin Bound Certs" 2>nul
    del /q /f "%PP%\Origin Bound Certs-journal" 2>nul
)

:: -- History --
if "%CLEAN_HISTORY%"=="1" (
    del /q /f "%PP%\History" 2>nul
    del /q /f "%PP%\History-journal" 2>nul
    del /q /f "%PP%\Visited Links" 2>nul
    del /q /f "%PP%\Top Sites" 2>nul
    del /q /f "%PP%\Top Sites-journal" 2>nul
    del /q /f "%PP%\Shortcuts" 2>nul
    del /q /f "%PP%\Shortcuts-journal" 2>nul
)

:: -- Cookies --
if "%CLEAN_COOKIES%"=="1" (
    del /q /f "%PP%\Cookies" 2>nul
    del /q /f "%PP%\Cookies-journal" 2>nul
    del /q /f "%PP%\Login Data" 2>nul
    del /q /f "%PP%\Login Data-journal" 2>nul
    rd /s /q "%PP%\Session Storage" 2>nul
    rd /s /q "%PP%\Local Storage" 2>nul
    rd /s /q "%PP%\IndexedDB" 2>nul
)

:: -- Form / Autofill Data --
if "%CLEAN_FORMDATA%"=="1" (
    del /q /f "%PP%\Web Data" 2>nul
    del /q /f "%PP%\Web Data-journal" 2>nul
)

:: -- Bookmarks --
if "%CLEAN_BOOKMARKS%"=="1" (
    del /q /f "%PP%\Bookmarks" 2>nul
    del /q /f "%PP%\Bookmarks.bak" 2>nul
)

:: -- Extensions --
if "%CLEAN_EXTENSIONS%"=="1" (
    rd /s /q "%PP%\Extensions" 2>nul
    rd /s /q "%PP%\Extension State" 2>nul
    rd /s /q "%PP%\Extension Rules" 2>nul
    del /q /f "%PP%\Secure Preferences" 2>nul
)

goto :eof
