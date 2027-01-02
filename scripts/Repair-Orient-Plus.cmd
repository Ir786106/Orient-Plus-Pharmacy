@echo off
pwsh.exe -NoProfile -File "%~dp0repair_and_setup_all.ps1" -Mode Resume -ConfirmDisposableLocal
echo.
echo Review the status above and .local\environment-health.json.
pause

