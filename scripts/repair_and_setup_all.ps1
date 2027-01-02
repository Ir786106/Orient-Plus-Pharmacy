#requires -Version 7.4
[CmdletBinding()]
param(
 [ValidateSet('Audit','RepairAndSetup','Verify','Resume')][string]$Mode='RepairAndSetup',
 [switch]$DryRun,[switch]$ConfirmDisposableLocal,
 [string]$FlutterInstallRoot
)
$ErrorActionPreference='Stop'
if(!$IsWindows){throw 'Windows workstation required; do not treat cloud runner as laptop.'}
$script:Root=Split-Path -Parent $PSScriptRoot
$script:Local=Join-Path $script:Root '.local'
$script:Mode=$Mode;$script:Dry=[bool]$DryRun;$script:Repair=$Mode -in 'RepairAndSetup','Resume'
$script:ConfirmDisposableLocal=[bool]$ConfirmDisposableLocal
# Use an explicitly selected or existing permitted development drive workspace; no global PATH edits.
$script:FlutterInstallRoot=$FlutterInstallRoot
if(!$script:FlutterInstallRoot -and [IO.Path]::GetPathRoot($script:Root) -eq 'D:\'){$script:FlutterInstallRoot='D:\workspace\orient-plus-toolchains'}
$script:Health=[ordered]@{};$script:Actions=[Collections.Generic.List[object]]::new()
$script:LocalEngine=$false;$script:ContainerVerified=$false;$script:TargetSafe=$false
if(!$DryRun -and $Mode -ne 'Audit'){
  $null=New-Item -ItemType Directory -Force -Path (Join-Path $script:Local 'environment-logs')
}
. "$PSScriptRoot/setup/common.ps1"
. "$PSScriptRoot/setup/system-tools.ps1"
. "$PSScriptRoot/setup/backend-project.ps1"
$oldPath=$env:PATH;$oldFlutter=$env:FLUTTER_ROOT;$runLock=$null
if(!$DryRun -and $Mode -ne 'Audit'){
  try{$runLock=[IO.File]::Open((Join-Path $script:Local 'environment-run.lock'),[IO.FileMode]::OpenOrCreate,[IO.FileAccess]::ReadWrite,[IO.FileShare]::None)}catch{throw 'Another setup run is active or checkpoint lock cannot be opened.'}
}
try {
  Push-Location $script:Root
  # Re-probe each phase on Resume: successful runtime checks skip installation, stale health is never trusted.
  $phases=@('System','Wsl','Docker','Git','Node','Flutter','Android','WindowsBuild','Supabase','Firebase','FlutterFire','Python','Project','Services','Verify')
  for($i=0;$i -lt $phases.Count;$i++){
    $phase=$phases[$i];Write-Host ("[{0}/15] {1} ({2})" -f ($i+1),$phase,$Mode)
    try{& "Phase-$phase"}catch{Action "Phase $phase" @{ok=$false;error='phase-exception (raw error withheld)';code=$null}}
    Save-Checkpoint $phase
  }
  $required=@('Windows','WSL','Linux','DockerDesktop','DockerEngine','DockerCompose','Git','Node','npm','Flutter','Dart','AndroidSDK','VisualStudio','SupabaseCLI','FirebaseCLI','FlutterFireCLI','Python','LocalTarget','FirebaseClientConfig','FlutterDependencies','LocalSupabase','LocalPostgreSQL','SupabaseAuth','SupabaseREST','SupabaseStorage','SupabaseStudio','FirebaseEmulator','Application')
  $missing=@($required|Where-Object {!$script:Health.Contains($_) -or !$script:Health[$_].runtimeVerified})
  Write-Host ('Verified components: '+($required.Count-$missing.Count)+'/'+$required.Count)
  foreach($n in $missing){if(!$script:Health.Contains($n)){Block $n 'phase-unverified'};Write-Host ("  Pending {0}: {1}" -f $n,$script:Health[$n].error)}
  # Full acceptance additionally requires local DB security/concurrency/Auth and native exact-source artifacts.
  Save-Checkpoint 'FinishedPartial'
  Write-Host 'Partial acceptance: no hosted action, connected enablement, restart or release.'
  exit 1
} finally {Pop-Location;$env:PATH=$oldPath;$env:FLUTTER_ROOT=$oldFlutter;if($runLock){$runLock.Dispose()}}

