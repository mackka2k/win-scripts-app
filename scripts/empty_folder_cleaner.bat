
@echo off
setlocal EnableExtensions
title Empty Folder Cleaner
chcp 65001 >nul 2>&1

set "SCRIPT_DIR=%~dp0"
set "PS_SCRIPT=%SCRIPT_DIR%assets\empty_folder_cleaner_inline_1.ps1"

echo ============================================
echo    Empty Folder Cleaner
echo ============================================
echo.

:: Check whether the PowerShell backend exists.
if not exist "%PS_SCRIPT%" (
    echo [ERROR] PowerShell script not found:
    echo "%PS_SCRIPT%"
    echo.
    echo Make sure the assets folder is next to this BAT file.
    pause
    exit /b 1
)

:: Select scan location.
echo Select scan location:
echo.
echo   [1] User Profile  (%USERPROFILE%)
echo   [2] Downloads only (%USERPROFILE%\Downloads)
echo   [3] Documents only (%USERPROFILE%\Documents)
echo   [4] Entire C: drive (slow; administrator access recommended)
echo   [5] Cancel
echo.

choice /C 12345 /N /M "Your choice (1-5): "
set "MENU_CHOICE=%ERRORLEVEL%"

if "%MENU_CHOICE%"=="5" (
    echo.
    echo Cancelled.
    exit /b 0
)

if "%MENU_CHOICE%"=="1" set "SCAN_PATH=%USERPROFILE%"
if "%MENU_CHOICE%"=="2" set "SCAN_PATH=%USERPROFILE%\Downloads"
if "%MENU_CHOICE%"=="3" set "SCAN_PATH=%USERPROFILE%\Documents"
if "%MENU_CHOICE%"=="4" set "SCAN_PATH=C:\."

:: Validate selected path.
if not defined SCAN_PATH (
    echo.
    echo [ERROR] Invalid location selection.
    pause
    exit /b 1
)

if not exist "%SCAN_PATH%" (
    echo.
    echo [ERROR] Scan location does not exist:
    echo "%SCAN_PATH%"
    pause
    exit /b 1
)

:: Select operation mode.
echo.
echo Scan location: "%SCAN_PATH%"
echo.
echo   [1] Preview only - show empty folders, delete nothing
echo   [2] Delete - remove empty folders found
echo.

choice /C 12 /N /M "Your choice (1/2): "
set "DELETE_CHOICE=%ERRORLEVEL%"

:: PowerShell backend expects an integer.
set "DELETE_VALUE=0"

if "%DELETE_CHOICE%"=="2" (
    set "DELETE_VALUE=1"
)

:: Confirm deletion.
echo.
if "%DELETE_VALUE%"=="1" (
    echo [!] Delete mode selected.
    echo Empty folders will be removed.
    echo.
    choice /C YN /N /M "Continue? (Y/N): "

    if errorlevel 2 (
        echo.
        echo Cancelled. Nothing was run.
        exit /b 0
    )
) else (
    echo Preview mode selected. No folders will be deleted.
)

:: Run PowerShell backend.
echo.
echo Starting scan...
echo.

powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass ^
    -File "%PS_SCRIPT%" ^
    -ScanPath "%SCAN_PATH%" ^
    -Delete %DELETE_VALUE%

set "PS_EXIT_CODE=%ERRORLEVEL%"

:: Display result.
echo.
echo ============================================

if "%PS_EXIT_CODE%"=="0" (
    echo    Operation completed.
) else (
    echo    Operation failed. Exit code: %PS_EXIT_CODE%
)

echo ============================================
echo.

pause
exit /b %PS_EXIT_CODE%
