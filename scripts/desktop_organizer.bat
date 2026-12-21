
@echo off
setlocal DisableDelayedExpansion
title Desktop Organizer
chcp 65001 >nul 2>&1

:: ============================================
:: CONFIGURATION
:: ============================================

set "SCRIPT_DIR=%~dp0"
set "SCRIPT_NAME=%~nx0"
set "DESKTOP=%USERPROFILE%\Desktop"
set "BACKUP_TARGETS=files"

set "BACKUP_SCRIPT=%SCRIPT_DIR%assets\common_backup.ps1"
set "ORGANIZER_SCRIPT=%SCRIPT_DIR%assets\desktop_organizer_inline_1.ps1"

:: ============================================
:: VALIDATION
:: ============================================

if not exist "%ORGANIZER_SCRIPT%" (
    echo [ERROR] Organizer script not found:
    echo %ORGANIZER_SCRIPT%
    goto :error
)

if not exist "%BACKUP_SCRIPT%" (
    echo [ERROR] Backup script not found:
    echo %BACKUP_SCRIPT%
    goto :error
)

if not exist "%DESKTOP%" (
    echo [ERROR] Desktop directory not found:
    echo %DESKTOP%
    goto :error
)

:: ============================================
:: BACKUP GUARD
:: ============================================

echo.
echo Checking backup status...

powershell -NoProfile -ExecutionPolicy Bypass -File "%BACKUP_SCRIPT%" -ScriptName "%SCRIPT_NAME%" -Targets "%BACKUP_TARGETS%"

set "PS_EXIT=%ERRORLEVEL%"

if not "%PS_EXIT%"=="0" (
    echo.
    echo [WARNING] Backup guard failed.
    echo.

    choice /C YN /N /M "Continue without backup? (Y/N): "

    if errorlevel 2 goto :cancel
    if errorlevel 1 goto :menu
)

:: ============================================
:: MAIN MENU
:: ============================================

:menu
cls

echo ============================================
echo             DESKTOP ORGANIZER
echo ============================================
echo.
echo Organizes loose desktop files into:
echo.
echo   Images, Documents, Media, Archives
echo   Code, Installers, Fonts, Torrents
echo   3D Models, Databases, Misc
echo.
echo Target: %DESKTOP%
echo.
echo ============================================
echo.
echo   [1] Organize    - Sort desktop files
echo   [2] Preview     - Show planned changes
echo   [3] Undo        - Reverse last operation
echo   [4] Exit
echo.
choice /C 1234 /N /M "Select an option: "

set "MODE=%ERRORLEVEL%"

if "%MODE%"=="1" goto :organize
if "%MODE%"=="2" goto :preview
if "%MODE%"=="3" goto :undo
if "%MODE%"=="4" goto :exit

goto :menu

:: ============================================
:: ORGANIZE
:: ============================================

:organize
cls

echo ============================================
echo                  ORGANIZE
echo ============================================
echo.
echo Shortcuts (.lnk, .url) are excluded by default.
echo Moving shortcuts may break their target paths.
echo.

choice /C YN /N /M "Include shortcuts? (Y/N): "

set "SHORTCUT_ARGS="

if errorlevel 2 goto :start_organize
if errorlevel 1 set "SHORTCUT_ARGS=-IncludeShortcuts"

:start_organize
echo.
echo Starting organization...
echo.

powershell -NoProfile -ExecutionPolicy Bypass -File "%ORGANIZER_SCRIPT%" %SHORTCUT_ARGS%

set "PS_EXIT=%ERRORLEVEL%"

if not "%PS_EXIT%"=="0" (
    echo.
    echo [ERROR] Organization failed. Exit code: %PS_EXIT%
    goto :error
)

echo.
echo ============================================
echo       ORGANIZATION COMPLETED
echo ============================================
echo.
echo TIP: Select Undo to reverse the operation.
goto :finish

:: ============================================
:: PREVIEW
:: ============================================

:preview
cls

echo ============================================
echo                   PREVIEW
echo ============================================
echo.
echo Preview mode - no files should be moved.
echo.

powershell -NoProfile -ExecutionPolicy Bypass -File "%ORGANIZER_SCRIPT%" -DryRun

set "PS_EXIT=%ERRORLEVEL%"

if not "%PS_EXIT%"=="0" (
    echo.
    echo [ERROR] Preview failed. Exit code: %PS_EXIT%
    goto :error
)

goto :finish

:: ============================================
:: UNDO
:: ============================================

:undo
cls

echo ============================================
echo                    UNDO
echo ============================================
echo.
echo Reversing the last organization...
echo.

powershell -NoProfile -ExecutionPolicy Bypass -File "%ORGANIZER_SCRIPT%" -Undo

set "PS_EXIT=%ERRORLEVEL%"

if not "%PS_EXIT%"=="0" (
    echo.
    echo [ERROR] Undo failed. Exit code: %PS_EXIT%
    goto :error
)

echo.
echo [SUCCESS] Undo completed.
goto :finish

:: ============================================
:: EXIT HANDLERS
:: ============================================

:finish
echo.
pause
goto :exit

:error
echo.
echo ============================================
echo                 ERROR
echo ============================================
echo.
pause
exit /b 1

:cancel
echo.
echo [CANCELLED] Operation aborted.
goto :exit

:exit
endlocal
exit /b 0