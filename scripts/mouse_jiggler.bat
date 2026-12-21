@echo off
setlocal EnableExtensions
title Teams Status Helper (Mouse Jiggler)
chcp 65001 >nul 2>&1

echo ============================================
echo    Teams Status Helper (Mouse Jiggler)
echo ============================================
echo.
echo This moves the mouse slightly at an interval to keep your PC active.
echo Use only if permitted by your workplace/device policy.
echo.
echo Controls:
echo  - Keep this window open while active
echo  - Press Ctrl+C or close the window to stop
echo.

set "INTERVAL=60"
set /p "INTERVAL=Seconds between moves (default 60): "
if "%INTERVAL%"=="" set "INTERVAL=60"
for /f "delims=0123456789" %%A in ("%INTERVAL%") do set "INTERVAL=60"
if %INTERVAL% LSS 5 set "INTERVAL=5"

echo.
echo Running... interval=%INTERVAL%s
echo.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0assets\mouse_jiggler_inline_1.ps1" -IntervalSeconds %INTERVAL%
exit /b %errorlevel%
