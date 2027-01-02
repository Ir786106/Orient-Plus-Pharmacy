#requires -Version 7.4
param([switch]$ConfirmDisposableLocal,[switch]$LaunchDemo)
$ErrorActionPreference='Stop'
if(!$ConfirmDisposableLocal){throw 'Confirm the intended disposable local environment explicitly. No existing data will be reset.'}
# Run a child shell; its environment result is independent of local services and release acceptance.
$shell=(Get-Process -Id $PID).Path
$started=[DateTimeOffset]::UtcNow
& $shell -NoProfile -File "$PSScriptRoot/repair_and_setup_all.ps1" -Mode Resume -ConfirmDisposableLocal
$root=Split-Path -Parent $PSScriptRoot
$health=Get-Content -Raw -LiteralPath (Join-Path $root '.local/environment-health.json')|ConvertFrom-Json
if([DateTimeOffset]::Parse($health.timestamp) -lt $started -or !$health.acceptance.localServicesReady -or !$health.acceptance.firebaseDemoEmulatorSmokeVerified){throw 'Local backends not fully verified. No application launched.'}
if($LaunchDemo){
  # Firebase emulator lives only for the foreground demo command; no production SDK or connected mode.
  $candidate=Join-Path $root '.local/node-tools/node_modules/.bin/firebase.cmd'
  $firebase=if(Test-Path $candidate){$candidate}else{(Get-Command firebase.cmd -ErrorAction Stop).Source}
  Push-Location (Join-Path $root 'apps/orient_plus_app')
  try{& $firebase emulators:exec --only auth --project demo-orient-plus-pharmacy --config (Join-Path $root 'firebase.emulator.json') 'flutter run -d chrome' 
    if($LASTEXITCODE -ne 0){throw 'Foreground demo launch failed.'}
  }finally{Pop-Location}
}else{Write-Host 'Verified local services. Firebase Auth emulator smoke exited; use -LaunchDemo for a foreground synthetic demo. Connected mode remains disabled.'}


