@echo off
setlocal
cd /d "%~dp0"
set "MODE=Live"
if /I "%~1"=="--demo" set "MODE=Showcase"
if /I "%MODE%"=="Showcase" (
  call Start-Presentation.cmd --prepare
) else (
  call Start-Library.cmd --prepare
)
if errorlevel 1 goto failed
powershell.exe -NoProfile -File "%~dp0tools\Start-Full.ps1" -Mode %MODE%
if errorlevel 1 goto failed
exit /b 0
:failed
echo Cannot complete the launch. See docs/WINDOWS.md. Start-Presentation.cmd also works without Android.
pause
exit /b 1
