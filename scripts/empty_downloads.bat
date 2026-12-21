@echo off
setlocal EnableExtensions EnableDelayedExpansion
title Empty Downloads
chcp 65001 >nul 2>&1

set "SCRIPT_BACKUP_TARGETS=files"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0assets\common_backup.ps1" -ScriptName "%~nx0" -Targets %SCRIPT_BACKUP_TARGETS%
if errorlevel 1 (
    echo [!] Backup guard failed.
    choice /C YN /N /M "Continue without backup? (Y/N): "
    if errorlevel 2 exit /b 1
)

echo ============================================
echo    Downloads Folder Cleaner
echo ============================================
echo.

set "DOWNLOADS=%USERPROFILE%\Downloads"

:: Show folder analysis
echo Analyzing Downloads folder...
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0assets\empty_downloads_inline_1.ps1"
echo.

echo ============================================
echo    Options:
echo ============================================
echo.
echo   [1] Delete ALL files and folders
echo   [2] Delete files older than 7 days
echo   [3] Delete files older than 30 days
echo   [4] Delete files older than 90 days
echo   [5] Delete only large files (^> 100 MB)
echo   [6] Delete by file type (select categories)
echo   [7] Open Downloads folder (no deletion)
echo   [8] Cancel
echo.
choice /C 12345678 /N /M "Your choice (1-8): "
set "CHOICE=%errorlevel%"

if "%CHOICE%"=="8" goto :end
if "%CHOICE%"=="7" (
    echo.
    echo Opening Downloads folder...
    explorer "%DOWNLOADS%"
    goto :end
)
if "%CHOICE%"=="1" (
    echo.
    echo WARNING: This will permanently delete ALL files in Downloads!
    choice /C YN /N /M "Are you sure? (Y/N): "
    if !errorlevel!==2 goto :end
    echo.
    echo Deleting all files...
    powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0assets\empty_downloads_inline_2.ps1" -Mode All
    goto :done
)
if "%CHOICE%"=="2" (
    echo.
    echo Deleting files older than 7 days...
    powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0assets\empty_downloads_inline_2.ps1" -Mode Age -Days 7
    goto :done
)
if "%CHOICE%"=="3" (
    echo.
    echo Deleting files older than 30 days...
    powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0assets\empty_downloads_inline_2.ps1" -Mode Age -Days 30
    goto :done
)
if "%CHOICE%"=="4" (
    echo.
    echo Deleting files older than 90 days...
    powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0assets\empty_downloads_inline_2.ps1" -Mode Age -Days 90
    goto :done
)
if "%CHOICE%"=="5" (
    echo.
    echo Deleting files larger than 100 MB...
    powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0assets\empty_downloads_inline_2.ps1" -Mode LargeFiles -SizeMB 100
    goto :done
)
if "%CHOICE%"=="6" (
    echo.
    echo Select file types to delete:
    echo.
    echo   [1] Installers    (.exe, .msi, .msix)
    echo   [2] Archives      (.zip, .rar, .7z, .tar, .gz, .iso)
    echo   [3] Images        (.jpg, .png, .gif, .bmp, .webp, .svg)
    echo   [4] Videos        (.mp4, .mkv, .avi, .mov, .webm)
    echo   [5] Documents     (.pdf, .doc, .docx, .txt, .xlsx, .pptx)
    echo   [6] Temp files    (.tmp, .crdownload, .partial)
    echo.
    echo Enter numbers without spaces (e.g. 126 for Installers+Archives+Temp):
    set /p "TYPES=Selection: "
    echo.
    echo Deleting selected file types...
    powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0assets\empty_downloads_inline_2.ps1" -Mode Types -TypeSelection "!TYPES!"
    goto :done
)

echo Invalid choice.
goto :end

:done
echo.
echo ============================================
echo    Cleanup Complete!
echo ============================================
echo.

:end
echo.
pause
exit /b 0
