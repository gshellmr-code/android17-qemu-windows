@echo off
setlocal
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0Start-Android17.ps1"
if errorlevel 1 (
  echo.
  echo Android 17 could not be started. Review the error above.
  pause
)
endlocal
