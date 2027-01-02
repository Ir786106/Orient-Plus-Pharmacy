#requires -Version 7.4
[CmdletBinding()]
param(
 [ValidateSet('Audit','RepairAndSetup','Verify','Resume')][string]$Mode='RepairAndSetup',
 [switch]$DryRun,[switch]$ConfirmDisposableLocal,
 [string]$FlutterInstallRoot,
 [ValidateSet('NotRun','NotNeeded','Completed','RestartRequired','Blocked','DeclinedOrUnavailable')][string]$AdminPrerequisiteStatus='NotRun'
)
$ErrorActionPreference='Stop'
if(!$IsWindows){throw 'Windows workstation required; do not treat cloud runner as laptop.'}
$script:Root=Split-Path -Parent $PSScriptRoot
$script:Local=Join-Path $script:Root '.local'
$script:Mode=$Mode;$script:Dry=[bool]$DryRun;$script:Repair=$Mode -in 'RepairAndSetup','Resume'
$script:ConfirmDisposableLocal=[bool]$ConfirmDisposableLocal
$script:AdminPrerequisiteStatus=$AdminPrerequisiteStatus
$script:IsAdmin=([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if($script:IsAdmin -and !$DryRun -and $Mode -ne 'Audit'){throw 'Run development setup in the ordinary user session; use windows_admin_setup.ps1 for reviewed system prerequisites.'}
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
. "$PSScriptRoot/setup/acceptance.ps1"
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
  $script:Acceptance=Get-SetupAcceptance $script:Health $script:Actions.ToArray() $AdminPrerequisiteStatus ([bool]($DryRun -or $Mode -eq 'Audit'))
  Write-Host ("Environment: {0}; local services ready: {1}; demo emulator smoke: {2}" -f $script:Acceptance.status,$script:Acceptance.localServicesReady,$script:Acceptance.firebaseDemoEmulatorSmokeVerified)
  foreach($n in $script:Acceptance.missingEnvironment){$reason=if($script:Health.Contains($n)){$script:Health[$n].error}else{'phase-unverified'};Write-Host ("  Pending {0}: {1}" -f $n,$reason)}
  Save-Checkpoint $script:Acceptance.status
  Write-Host 'Authentication, full application and native release acceptance remain separate and not accepted. No hosted mutation or release.'
  exit $script:Acceptance.exitCode
} finally {Pop-Location;$env:PATH=$oldPath;$env:FLUTTER_ROOT=$oldFlutter;if($runLock){$runLock.Dispose()}}


