@echo off
setlocal

set "PS=pwsh"
where pwsh >nul 2>&1
if errorlevel 1 set "PS=powershell"

%PS% -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1" %*