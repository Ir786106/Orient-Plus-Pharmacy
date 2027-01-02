# Dependency-free PowerShell tests, no install or live provider activity.
$ErrorActionPreference='Stop'
$script:Root=Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
. "$PSScriptRoot/common.ps1"
$script:Health=[ordered]@{};$script:Actions=[Collections.Generic.List[object]]::new()
$script:Mode='Audit';$script:Repair=$true;$script:Dry=$true
$count=0
function Assert($condition,$label){if(!$condition){throw "FAIL: $label"};$script:count++;Write-Host "PASS: $label"}
Assert (!(Can-Repair)) 'Dry-run suppresses remediation'
$script:Dry=$false;$script:Repair=$false
Assert (!(Can-Repair)) 'Audit/verify cannot repair'
$script:Repair=$true
Assert (Can-Repair) 'Explicit repair enables actions'
$r=Invoke-Bounded '' @()
Assert (!$r.ok -and $r.error -eq 'not-found') 'Missing executable classified'
$shell=(Get-Process -Id $PID).Path
$r=Invoke-Bounded $shell @('-NoProfile','-Command','Write-Output 1.2.3; exit 0') 10
Assert ($r.ok -and $r.code -eq 0) 'Native child exit code preserved'
Report Probe $r
Assert ($script:Health.Probe.version -eq '1.2.3') 'Version extracted'
Report Probe @{ok=$true;code=0;error='';output='v26.5.0'}
Assert ($script:Health.Probe.version -eq '26.5.0') 'Prefixed Node version extracted correctly'
$r=Invoke-Bounded $shell @('-NoProfile','-Command','Write-Output SECRET_FIXTURE; exit 17') 10
Action 'redacted fixture' $r
Assert (!$r.ok -and $r.code -eq 17 -and (($script:Actions|ConvertTo-Json) -notmatch 'SECRET_FIXTURE')) 'Failure and redaction preserved'
$r=Invoke-Bounded $shell @('-NoProfile','-Command','Start-Sleep -Seconds 20') 1
Assert (!$r.ok -and $r.error -eq 'timeout') 'Child timeout enforced'
$r=Invoke-Bounded 'fake.cmd' @('unsafe&argument')
Assert (!$r.ok -and $r.error -eq 'unsafe-batch-argument') 'Batch metacharacters fail closed'
$old=$env:DOCKER_HOST
try{$env:DOCKER_HOST='tcp://example.invalid:2375';$rejected=$false;try{Assert-Target}catch{$rejected=$true};Assert $rejected 'Remote Docker override rejected'}finally{$env:DOCKER_HOST=$old}
foreach($f in @(Get-ChildItem $PSScriptRoot -Filter *.ps1)+@(Get-Item "$script:Root/scripts/repair_and_setup_all.ps1","$script:Root/scripts/start_all_services.ps1","$script:Root/scripts/stop_all_services.ps1","$script:Root/scripts/health_check.ps1")){
  $t=$null;$e=$null;$null=[System.Management.Automation.Language.Parser]::ParseFile($f.FullName,[ref]$t,[ref]$e)
  Assert ($e.Count -eq 0) ('Syntax '+$f.Name)
}
Write-Host "$count automation checks passed."

