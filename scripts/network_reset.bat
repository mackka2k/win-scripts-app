@echo off
setlocal EnableExtensions EnableDelayedExpansion
title Network Reset
chcp 65001 >nul 2>&1

set "SCRIPT_BACKUP_TARGETS=registry network firewall"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0assets\common_backup.ps1" -ScriptName "%~nx0" -Targets %SCRIPT_BACKUP_TARGETS%
if errorlevel 1 (
    echo [!] Backup guard failed.
    choice /C YN /N /M "Continue without backup? (Y/N): "
    if errorlevel 2 exit /b 1
)

echo ============================================
echo    Network Reset
echo ============================================
echo.
echo This will reset common Windows network settings:
echo  - Winsock catalog and TCP/IP stack
echo  - IP release/renew and DNS cache
echo  - Windows Firewall rules to defaults
echo  - NetBIOS/ARP caches
echo  - User proxy settings (HKCU)
echo  - Restart active network adapters (best effort)
echo.
echo WARNING: You may lose connectivity temporarily.
echo A reboot is recommended after completion.
echo.

net session >nul 2>&1
if %errorLevel% neq 0 (
    echo [!] ERROR: Administrator privileges are required.
    echo     Right-click and run as Administrator, or use the launcher elevation.
    pause
    exit /b 1
)

choice /C YN /N /M "Continue with network reset? (Y/N): "
if errorlevel 2 (
    echo Cancelled.
    exit /b 0
)

echo.
echo [1/10] Resetting Winsock catalog...
netsh winsock reset
echo [OK]

echo [2/10] Resetting TCP/IP stack...
netsh int ip reset
echo [OK]

echo [3/10] Releasing IP configuration...
ipconfig /release >nul 2>&1
echo [OK]

echo [4/10] Renewing IP configuration...
ipconfig /renew >nul 2>&1
echo [OK]

echo [5/10] Flushing DNS cache...
ipconfig /flushdns >nul 2>&1
echo [OK]

echo [6/10] Resetting Windows Firewall to defaults...
netsh advfirewall reset >nul 2>&1
echo [OK]

echo [7/10] Restarting active network adapters...
powershell -NoProfile -ExecutionPolicy Bypass -Command "try { Get-NetAdapter -ErrorAction Stop | Where-Object { $_.Status -eq 'Up' } | Restart-NetAdapter -Confirm:$false -ErrorAction SilentlyContinue } catch { }" >nul 2>&1
echo [OK]

echo [8/10] Clearing user proxy settings...
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings" /v "ProxyEnable" /t REG_DWORD /d 0 /f >nul 2>&1
reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings" /v "ProxyServer" /f >nul 2>&1
echo [OK]

echo [9/10] Resetting NetBIOS cache...
nbtstat -R >nul 2>&1
nbtstat -RR >nul 2>&1
echo [OK]

echo [10/10] Clearing ARP cache...
arp -d * >nul 2>&1
echo [OK]

echo.
echo ============================================
echo    Network reset complete
echo ============================================
echo.
echo Please reboot your computer for all changes to take effect.
echo.
choice /C YN /N /M "Reboot now? (Y/N): "
if not errorlevel 2 (
    echo Rebooting in 10 seconds... (close this window to cancel)
    shutdown /r /t 10 /c "Network Reset completed"
)
echo.
pause
exit /b 0
