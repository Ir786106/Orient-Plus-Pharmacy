@echo off
setlocal
rem Prefer a verified existing PowerShell 7 before the normal Windows PowerShell policy.
set "ORIENT_PWSH="
if exist "%ProgramFiles%\PowerShell\7\pwsh.exe" set "ORIENT_PWSH=%ProgramFiles%\PowerShell\7\pwsh.exe"
if not defined ORIENT_PWSH if exist "%~dp0..\.local\powershell7\pwsh.exe" set "ORIENT_PWSH=%~dp0..\.local\powershell7\pwsh.exe"
if not defined ORIENT_PWSH (
  where pwsh.exe >nul 2>nul
  if not errorlevel 1 set "ORIENT_PWSH=pwsh.exe"
)
if not defined ORIENT_PWSH goto winps
"%ORIENT_PWSH%" -NoProfile -NonInteractive -Command "if ($PSVersionTable.PSVersion -ge [version]'7.4') { exit 0 } else { exit 1 }"
if errorlevel 1 goto winps
goto launch
:winps
set "ORIENT_PWSH=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
:launch
if /I "%~1"=="--dry-run" (
  "%ORIENT_PWSH%" -NoProfile -File "%~dp0owner_bootstrap.ps1" -DryRun -NoElevation
) else (
  "%ORIENT_PWSH%" -NoProfile -File "%~dp0owner_bootstrap.ps1"
)
set "ORIENT_EXIT=%ERRORLEVEL%"
echo.
echo Recovery exit code: %ORIENT_EXIT%. Review .local\environment-health.json and admin-prerequisites.json.
echo If PowerShell reports script execution disabled, the launcher cannot override that policy.
if /I not "%~1"=="--dry-run" pause
exit /b %ORIENT_EXIT%

