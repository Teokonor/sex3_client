@echo off
setlocal
cd /d "%~dp0"
set "UPDATER=%TEMP%\sex3_updater.ps1"
copy /Y "%~dp0updater.ps1" "%UPDATER%" >nul
if errorlevel 1 (
  echo Could not prepare updater.
  pause
  exit /b 1
)
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%UPDATER%"
if errorlevel 1 pause
endlocal
