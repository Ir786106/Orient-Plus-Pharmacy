#requires -Version 5.1
# Ordinary interactive owner bootstrap; works before PowerShell 7 is installed.
[CmdletBinding()]
param([switch]$DryRun,[switch]$NoElevation)
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot;$local=Join-Path $root '.local'
$identity=[Security.Principal.WindowsIdentity]::GetCurrent()
$isAdmin=([Security.Principal.WindowsPrincipal]$identity).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
$managed=$identity.Name -match '(?i)(^|\\)CodexSandbox[^\\]*$' -or ![Environment]::UserInteractive
$system=[Environment]::GetFolderPath([Environment+SpecialFolder]::System)
$winps=Join-Path $system 'WindowsPowerShell/v1.0/powershell.exe'
$portable=Join-Path $local 'powershell7'
function Probe-Pwsh([string]$p){
  if(!$p -or !(Test-Path -LiteralPath $p -PathType Leaf)){return $false}
  try{
    $x=New-Object Diagnostics.Process
    $x.StartInfo.FileName=$p;$x.StartInfo.Arguments='-NoProfile -NonInteractive -Command "$PSVersionTable.PSVersion.ToString()"'
    $x.StartInfo.UseShellExecute=$false;$x.StartInfo.CreateNoWindow=$true;$x.StartInfo.RedirectStandardOutput=$true;$x.StartInfo.RedirectStandardError=$true
    $null=$x.Start();$o=$x.StandardOutput.ReadToEndAsync();$e=$x.StandardError.ReadToEndAsync()
    if(!$x.WaitForExit(10000)){try{$x.Kill()}catch{};return $false}
    if(!$o.Wait(2000) -or !$e.Wait(2000)){return $false}
    return ($x.ExitCode -eq 0 -and $o.Result.Trim() -match '^7\.\d+\.\d+$' -and [version]$o.Result.Trim() -ge [version]'7.4')
  }catch{return $false}finally{if($x){$x.Dispose()}}
}
function Find-Pwsh {
  $cmd=Get-Command pwsh.exe -CommandType Application -ErrorAction SilentlyContinue|Select-Object -First 1
  foreach($p in @((Join-Path $env:ProgramFiles 'PowerShell/7/pwsh.exe'),(Join-Path $portable 'pwsh.exe'),$(if($cmd){$cmd.Source}))){
    if(Probe-Pwsh $p){return $p}
  }
}
function Install-PwshPortable {
  # Microsoft's official portable ZIP in a private user directory. No global policy or PATH edit.
  if(Test-Path -LiteralPath $portable){Write-Host 'Existing portable directory preserved; manual inspection required.';return}
  if([Environment]::Is64BitOperatingSystem -and $env:PROCESSOR_ARCHITECTURE -in 'AMD64','ARM64'){
    $arch=if($env:PROCESSOR_ARCHITECTURE -eq 'ARM64'){'arm64'}else{'x64'}
  }else{Write-Host 'No reviewed portable PowerShell target for this architecture.';return}
  try{
    $meta=Invoke-RestMethod -Uri 'https://api.github.com/repos/PowerShell/PowerShell/releases/latest' -UseBasicParsing -TimeoutSec 20 -Headers @{'User-Agent'='Orient-Plus-Owner-Bootstrap'}
    if($meta.prerelease -or $meta.draft -or $meta.tag_name -notmatch '^v7\.\d+\.\d+$'){throw 'release-not-stable'}
    $ver=$meta.tag_name.Substring(1);if([version]$ver -lt [version]'7.4'){throw 'unsupported-version'}
    $name="PowerShell-$ver-win-$arch.zip"
    $asset=@($meta.assets|Where-Object {$_.name -eq $name -and $_.digest -match '^sha256:[0-9a-fA-F]{64}$'})
    $url="https://github.com/PowerShell/PowerShell/releases/download/$($meta.tag_name)/$name"
    if($asset.Count -ne 1 -or $asset[0].browser_download_url -ne $url){throw 'release-integrity-metadata-missing'}
    $stage=Join-Path $local ('pwsh-download-'+[guid]::NewGuid().ToString('N'));$null=New-Item -ItemType Directory -Path $stage
    $zip=Join-Path $stage $name;Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 180 -OutFile $zip
    if((Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash -ne $asset[0].digest.Substring(7)){throw 'archive-checksum-mismatch'}
    $extract=Join-Path $stage 'extracted';Expand-Archive -LiteralPath $zip -DestinationPath $extract
    $exe=Join-Path $extract 'pwsh.exe';$sig=Get-AuthenticodeSignature -FilePath $exe
    if($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch '(?i)(^|, )O=Microsoft Corporation(,|$)'){throw 'publisher-signature-unverified'}
    if(!(Probe-Pwsh $exe)){throw 'runtime-verification-failed'}
    Move-Item -LiteralPath $extract -Destination $portable -ErrorAction Stop
    Write-Host 'Official portable PowerShell installed and verified.'
  }catch{Write-Host 'Official PowerShell portable installation unavailable or integrity check failed. Existing files preserved.'}
}
function Probe-Wsl([string]$arguments,[int]$seconds){
  $wsl=Join-Path $system 'wsl.exe'
  try{
    $p=New-Object Diagnostics.Process;$p.StartInfo.FileName=$wsl;$p.StartInfo.Arguments=$arguments;$p.StartInfo.UseShellExecute=$false;$p.StartInfo.RedirectStandardOutput=$true;$p.StartInfo.RedirectStandardError=$true;$p.StartInfo.CreateNoWindow=$true
    $null=$p.Start();$o=$p.StandardOutput.ReadToEndAsync();$e=$p.StandardError.ReadToEndAsync()
    if(!$p.WaitForExit($seconds*1000)){try{$p.Kill()}catch{};return @{ok=$false;output=''}}
    if(!$o.Wait(2000) -or !$e.Wait(2000)){return @{ok=$false;output=''}}
    return @{ok=($p.ExitCode -eq 0);output=$o.Result.Replace([string][char]0,'')}
  }catch{return @{ok=$false;output=''}}finally{if($p){$p.Dispose()}}
}
function Needs-SystemAudit {
  # Unknown WSL runtime triggers only a privileged feature audit, never blind repair.
  $list=Probe-Wsl '--list --verbose' 15
  if(!$list.ok -or $list.output -notmatch '(?m)^\s*\*\s+.*\s+2\s*$'){return $true}
  $linux=Probe-Wsl '--exec uname -s' 20
  return (!$linux.ok -or $linux.output.Trim() -ne 'Linux')
}
if($isAdmin){Write-Host 'Run this launcher normally, not as administrator. Only the reviewed system child may elevate.';exit 20}
$pwsh=Find-Pwsh
$need=Needs-SystemAudit
Write-Host ("PowerShell 7.4+: {0}; system prerequisite audit needed: {1}; managed or noninteractive: {2}" -f [bool]$pwsh,$need,$managed)
if($DryRun){Write-Host 'Dry-run: no UAC, downloads, state writes or repairs.';exit 0}
$null=New-Item -ItemType Directory -Force -Path $local
$lock=$null
try{$lock=[IO.File]::Open((Join-Path $local 'owner-launch.lock'),[IO.FileMode]::OpenOrCreate,[IO.FileAccess]::ReadWrite,[IO.FileShare]::None)}catch{Write-Host 'Another owner launcher is active or lock unavailable.';exit 20}
try{
  $adminStatus='NotNeeded'
  if($need){
    if($managed -or $NoElevation){$adminStatus='Blocked';Write-Host 'UAC is not requested in this managed/noninteractive or explicitly non-elevating session.'}
    else{
      Write-Host 'One UAC request for the reviewed Windows feature/kernel prerequisite script only. No developer packages or project code will run elevated.'
      $adminFile=Join-Path $PSScriptRoot 'windows_admin_setup.ps1'
      if($adminFile -match '["\r\n]'){throw 'invalid-admin-script-path'}
      try{
        $child=Start-Process -FilePath $winps -ArgumentList ('-NoProfile -File "'+$adminFile+'" -Mode Repair') -WorkingDirectory $system -Verb RunAs -Wait -PassThru -ErrorAction Stop
        $adminStatus=switch($child.ExitCode){0{'Completed'}10{'RestartRequired'}default{'Blocked'}}
      }catch{$adminStatus='DeclinedOrUnavailable';Write-Host 'Elevation declined or unavailable; continuing independent user-level work.'}
    }
  }
  $checkpoint=[ordered]@{schema=1;status=$adminStatus;timestamp=[DateTime]::UtcNow.ToString('o');nextPhase=if($adminStatus -eq 'RestartRequired'){'RebootThenRevalidate'}else{'UserSetup'}}
  $target=Join-Path $local 'admin-prerequisites.json';$tmp=$target+'.tmp'
  [IO.File]::WriteAllText($tmp,($checkpoint|ConvertTo-Json))
  if(Test-Path -LiteralPath $target){[IO.File]::Replace($tmp,$target,(Join-Path $local 'admin-prerequisites.previous.json'))}else{[IO.File]::Move($tmp,$target)}
  if(!$pwsh -and !$managed){Install-PwshPortable;$pwsh=Find-Pwsh}
  if(!$pwsh){Write-Host 'PowerShell 7.4+ unavailable. Prerequisite checkpoint preserved.';exit 20}
  # Parent remains ordinary user; never use the elevated child for developer setup.
  & $pwsh -NoProfile -File (Join-Path $PSScriptRoot 'repair_and_setup_all.ps1') -Mode Resume -ConfirmDisposableLocal -AdminPrerequisiteStatus $adminStatus
  exit $LASTEXITCODE
}finally{if($lock){$lock.Dispose()}}

