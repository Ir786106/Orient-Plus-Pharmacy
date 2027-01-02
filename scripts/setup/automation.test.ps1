# Dependency-free PowerShell tests, no install or live provider activity.
$ErrorActionPreference='Stop'
$script:Root=Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
. "$PSScriptRoot/common.ps1"
. "$PSScriptRoot/acceptance.ps1"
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
# Synthetic current-run evidence only: no installation, UAC or actual service mutation.
$healthy=[ordered]@{}
foreach($n in 'Windows','WSL','Linux','WSL2','DockerCLI','DockerDesktop','DockerEngine','DockerCompose','Git','Node','npm','Flutter','Dart','Java','AndroidSDK','VisualStudio','SupabaseCLI','FirebaseCLI','FlutterFireCLI','Python','LocalTarget','FirebaseClientConfig','FlutterDependencies'){
  $healthy[$n]=@{runtimeVerified=$true;configured='Yes';error=''}
}
$a=Get-SetupAcceptance $healthy @() 'Completed' $false
Assert ($a.exitCode -eq 0 -and $a.environmentReady -and !$a.localServicesReady) 'Environment success does not imply services or release'
Assert ($a.authenticationAcceptance -eq 'NotAccepted' -and $a.fullApplicationAcceptance -eq 'NotAccepted' -and $a.nativeReleaseAcceptance -eq 'NotAccepted') 'Production and release gates remain independent'
$a=Get-SetupAcceptance $healthy @() 'RestartRequired' $false
Assert ($a.exitCode -eq 2 -and !$a.environmentReady -and $a.restartRequired) 'Pending reboot blocks completion'
$a=Get-SetupAcceptance $healthy @() 'DeclinedOrUnavailable' $false
Assert ($a.exitCode -eq 2 -and !$a.environmentReady) 'Declined elevation cannot claim completion'
$a=Get-SetupAcceptance $healthy @() 'Completed' $true
Assert ($a.status -eq 'AuditOnly' -and $a.exitCode -ne 0) 'Dry-run evidence is not acceptance'
$healthy.Flutter.runtimeVerified=$false
$a=Get-SetupAcceptance $healthy @() 'NotRun' $false
Assert ($a.status -eq 'EnvironmentPartial' -and $a.exitCode -eq 1 -and $a.missingEnvironment -contains 'Flutter') 'Partial runtime missing tool'
$healthy.Flutter.error='flutter-cache-permission-blocked'
$a=Get-SetupAcceptance $healthy @() 'NotRun' $false
Assert ($a.status -eq 'EnvironmentBlocked' -and $a.exitCode -eq 2) 'Permission blocker classified'
$healthy.Flutter.runtimeVerified=$true;$healthy.Flutter.error=''
foreach($n in 'LocalSupabase','LocalPostgreSQL','SupabaseAuth','SupabaseREST','SupabaseStorage','SupabaseStudio','FirebaseEmulator','Application'){$healthy[$n]=@{runtimeVerified=$true;configured='Yes';error=''}}
$a=Get-SetupAcceptance $healthy @() 'Completed' $false
Assert ($a.localServicesReady -and $a.firebaseDemoEmulatorSmokeVerified -and !$a.databaseLocalSecurityAndConcurrencyVerified -and !$a.syntheticWebBuildAndTestsVerified) 'Endpoint/emulator states do not prove database or app tests'
$actions=@(@{action='Disposable DB lint and nested pgTAP suites';ok=$true},@{action='Actual local concurrency suite';ok=$true},@{action='Flutter analyze';ok=$true},@{action='Flutter tests';ok=$true})
$a=Get-SetupAcceptance $healthy $actions 'Completed' $false
Assert ($a.databaseLocalSecurityAndConcurrencyVerified -and $a.syntheticWebBuildAndTestsVerified -and $a.nativeReleaseAcceptance -eq 'NotAccepted') 'Separate local test gates require current-run actions'
$a=Get-SetupAcceptance $healthy @(@{action='Phase Verify';ok=$false}) 'Completed' $false
Assert (!$a.environmentReady -and $a.exitCode -ne 0) 'Phase exception blocks completion'
foreach($f in @(Get-ChildItem $PSScriptRoot -Filter *.ps1)+@(Get-Item "$script:Root/scripts/repair_and_setup_all.ps1","$script:Root/scripts/start_all_services.ps1","$script:Root/scripts/stop_all_services.ps1","$script:Root/scripts/health_check.ps1","$script:Root/scripts/windows_admin_setup.ps1","$script:Root/scripts/owner_bootstrap.ps1")){
  $t=$null;$e=$null;$null=[System.Management.Automation.Language.Parser]::ParseFile($f.FullName,[ref]$t,[ref]$e)
  Assert ($e.Count -eq 0) ('Syntax '+$f.Name)
}
Write-Host "$count automation checks passed."


