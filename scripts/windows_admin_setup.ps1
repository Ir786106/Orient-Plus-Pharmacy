#requires -Version 5.1
# Reviewed system-only phase. No project modules, credentials, package managers,
# user PATH executables, application builds, or workspace writes under elevation.
[CmdletBinding()]
param([ValidateSet('Audit','Repair')][string]$Mode='Audit')
$ErrorActionPreference='Stop'
$admin=([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if(!$admin){Write-Host 'Administrator feature query requires an owner-approved elevated session.';exit 20}
if([Environment]::OSVersion.Version.Build -lt 19041){Write-Host 'Windows build does not meet the supported WSL 2 installation baseline.';exit 20}
$system=[Environment]::GetFolderPath([Environment+SpecialFolder]::System)
$wsl=Join-Path $system 'wsl.exe'
$featureNames=@('Microsoft-Windows-Subsystem-Linux','VirtualMachinePlatform')
$restart=$false;$blocked=$false
$firmwareDisabled=$false
try{
  $cpus=@(Get-CimInstance Win32_Processor -OperationTimeoutSec 5 -ErrorAction Stop)
  $hostInfo=Get-CimInstance Win32_ComputerSystem -OperationTimeoutSec 5 -ErrorAction Stop
  if($cpus.Count -gt 0 -and @($cpus|Where-Object {$_.VirtualizationFirmwareEnabled -ne $false}).Count -eq 0 -and $hostInfo.HypervisorPresent -eq $false){
    $firmwareDisabled=$true;Write-Host 'Virtualization firmware is reported disabled and no hypervisor is present; verify the owner BIOS/UEFI setting.'
  }else{Write-Host 'Virtualization firmware is not conclusively disabled by the available Windows evidence.'}
}catch{Write-Host 'Virtualization firmware state unavailable; no BIOS change inferred.'}
try{
  Import-Module (Join-Path $system 'WindowsPowerShell/v1.0/Modules/Dism/Dism.psd1') -ErrorAction Stop
  $features=@(foreach($n in $featureNames){Get-WindowsOptionalFeature -Online -FeatureName $n -ErrorAction Stop})
  if($features.Count -ne 2){throw 'feature-query-incomplete'}
  foreach($f in $features){Write-Host ("Windows feature {0}: {1}" -f $f.FeatureName,$f.State)}
  if(@($features|Where-Object {$_.State -match 'Pending'}).Count){$restart=$true}
  $disabled=@($features|Where-Object {$_.State -eq 'Disabled' -or $_.State -eq 'DisabledWithPayloadRemoved'})
  if(!$restart -and $disabled.Count -and $firmwareDisabled){$blocked=$true;Write-Host 'Feature repair deferred until firmware virtualization is verified.'}
  if(!$restart -and !$blocked -and $disabled.Count){
    if($Mode -eq 'Repair'){
      foreach($f in $disabled){
        if($f.FeatureName -notin $featureNames){throw 'unexpected-feature'}
        # DISM services the Windows image; allow it to finish normally. No forced restart.
        $result=Enable-WindowsOptionalFeature -Online -FeatureName $f.FeatureName -All -NoRestart -ErrorAction Stop
        $restart=$restart -or [bool]$result.RestartNeeded
        Write-Host ("Feature remediation completed: {0}" -f $f.FeatureName)
      }
      $features=@(foreach($n in $featureNames){Get-WindowsOptionalFeature -Online -FeatureName $n -ErrorAction Stop})
      if(@($features|Where-Object {$_.State -match 'Pending'}).Count){$restart=$true}
    }else{$blocked=$true}
  }
  if(!$restart -and @($features|Where-Object {$_.State -ne 'Enabled'}).Count){$blocked=$true}
}catch{Write-Host 'Windows feature query/remediation blocked (details withheld).';$blocked=$true}
# Do not install distributions under an elevated/different user's account.
# Only an explicit kernel-update error selects the supported WSL update command.
if(!$restart -and !$blocked -and (Test-Path -LiteralPath $wsl -PathType Leaf)){
  try{
    $p=New-Object Diagnostics.Process
    $p.StartInfo.FileName=$wsl;$p.StartInfo.Arguments='--status'
    $p.StartInfo.UseShellExecute=$false;$p.StartInfo.RedirectStandardOutput=$true;$p.StartInfo.RedirectStandardError=$true;$p.StartInfo.CreateNoWindow=$true
    $null=$p.Start();$o=$p.StandardOutput.ReadToEndAsync();$e=$p.StandardError.ReadToEndAsync()
    if($p.WaitForExit(20000) -and $o.Wait(2000) -and $e.Wait(2000)){
      $raw=($o.Result+$e.Result).Replace([string][char]0,'')
      if($p.ExitCode -ne 0 -and $raw -match '(?i)kernel.{0,80}(update|upgrade)|update.{0,80}kernel'){
        if($Mode -eq 'Repair'){
          # Official system WSL updater may service Windows; do not interrupt it or force reboot.
          & $wsl --update | Out-Null
          if($LASTEXITCODE -ne 0){$blocked=$true;Write-Host 'WSL kernel update did not succeed.'}else{Write-Host 'WSL kernel update completed; ordinary user runtime recheck required.'}
        }else{$blocked=$true}
      }elseif($p.ExitCode -ne 0){$blocked=$true;Write-Host 'WSL status requires further owner-session verification.'}
    }else{Write-Host 'WSL status probe timed out.';try{$p.Kill()}catch{};$blocked=$true}
  }catch{Write-Host 'WSL status/update unavailable.';$blocked=$true}finally{if($p){$p.Dispose()}}
}
# Visual Studio and Docker installers may require license, edition, disk and
# product-specific approvals. Do not install or modify them under a generic UAC grant.
# Existing installations and C++ workload are detected by normal-user setup.
Write-Host 'System phase does not install Docker, Visual Studio, distributions, or application packages.'
if($restart){Write-Host 'Restart required or pending. No restart performed.';exit 10}
if($blocked){exit 20}
Write-Host 'Windows prerequisite feature audit completed. User-level WSL/Docker runtime verification still required.'
exit 0

