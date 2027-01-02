# Phases 01-08: audit, WSL, Docker, Git, Node, Flutter, Android, Windows.
function Phase-System {
  $v=[Environment]::OSVersion.Version
  $script:IsAdmin=([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
  $script:Health.Windows=[ordered]@{installed='Yes';configured='Yes';running='Yes';runtimeVerified=$true;version=$v.ToString();error='';administrator=$script:IsAdmin;architecture=[Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString();freeBytes=(Get-PSDrive -Name ([IO.Path]::GetPathRoot($script:Root).Substring(0,1))).Free}
  try{$os=Get-CimInstance Win32_OperatingSystem -OperationTimeoutSec 4 -ErrorAction Stop;$script:Health.Windows.ramBytes=[long]$os.TotalVisibleMemorySize*1024}catch{$script:Health.Windows.ramBytes=$null}
  try{$cpu=Get-CimInstance Win32_Processor -OperationTimeoutSec 4 -ErrorAction Stop|Select-Object -First 1;$script:Health.Windows.virtualizationFirmware=$cpu.VirtualizationFirmwareEnabled}catch{$script:Health.Windows.virtualizationFirmware=$null}
}
function Phase-Wsl {
  $w=Find-Tool 'wsl.exe';$s=Invoke-Bounded $w @('--status');$v=Invoke-Bounded $w @('--version');$l=Invoke-Bounded $w @('--list','--verbose')
  Action 'WSL status' $s;Action 'WSL version' $v;Action 'WSL distribution list' $l
  # Windows feature/kernel servicing belongs exclusively to windows_admin_setup.ps1.
  $is2=$l.ok -and $l.output -match '(?m)^\s*\*\s+.*\s+2\s*$'
  $runtime=if($l.ok -and $script:AdminPrerequisiteStatus -ne 'RestartRequired'){Invoke-Bounded $w @('--exec','uname','-s') 25}else{@{ok=$false;error=if($script:AdminPrerequisiteStatus -eq 'RestartRequired'){'owner-restart-required'}else{$l.error};code=$l.code;output=''}}
  if($runtime.ok -and $runtime.output.Trim() -ne 'Linux'){$runtime.ok=$false;$runtime.error='unexpected-linux-runtime-output'}
  Report WSL $s;if($v.ok -and $v.output -match '\d+\.\d+\.\d+'){$script:Health.WSL.version=$Matches[0]}
  Report Linux $runtime '' $(if($runtime.ok){'Yes'}else{'Unknown'})
  Report WSL2 @{ok=($is2 -and $runtime.ok);code=$null;error=if($is2 -and $runtime.ok){''}else{'default-wsl2-runtime-unverified'};output=''}
  if($runtime.ok){$script:Health.WSL.runtimeVerified=$true;$script:Health.WSL.configured='Yes'}
}
function Phase-Docker {
  $script:Docker=Find-Tool 'docker.exe'
  $cli=Invoke-Bounded $script:Docker @('--version')
  if(!$script:Docker -and (Can-Repair)){Install-Winget 'Docker.DockerDesktop';$script:Docker=Find-Tool 'docker.exe';$cli=Invoke-Bounded $script:Docker @('--version')}
  Report DockerCLI $cli;Report DockerDesktop $cli
  $script:Health.DockerDesktop.runtimeVerified=$false;$script:Health.DockerDesktop.error='desktop-engine-not-runtime-verified';$script:Health.DockerDesktop.running='Unknown'
  Report DockerCompose (Invoke-Bounded $script:Docker @('compose','version'))
  Action 'Docker context list' (Invoke-Bounded $script:Docker @('context','ls'))
  Action 'Docker current context' (Invoke-Bounded $script:Docker @('context','show'))
  if($script:AdminPrerequisiteStatus -eq 'RestartRequired'){Block DockerEngine 'owner-restart-required';return}
  if(Local-Docker){Action 'Docker client/server version' (Invoke-Bounded $script:Docker @('version'))}
  $info=if(Local-Docker){Invoke-Bounded $script:Docker @('info','--format','{{.ServerVersion}}')}else{@{ok=$false;code=$null;error='local-context-not-verified';output=''}}
  if(!$info.ok -and (Can-Repair) -and $cli.ok -and !$env:DOCKER_HOST -and !$env:DOCKER_CONTEXT){
    # The supported Docker Desktop command, not an elevated process or settings rewrite.
    Action 'Docker Desktop supported startup' (Invoke-Bounded $script:Docker @('desktop','start','--timeout','35') 45)
    $info=if(Local-Docker){Invoke-Bounded $script:Docker @('info','--format','{{.ServerVersion}}')}else{@{ok=$false;code=$null;error='local-context-not-verified';output=''}}
  }
  $script:LocalEngine=$info.ok -and (Local-Docker)
  if($script:LocalEngine){
    $script:Health.DockerDesktop.running='Yes'
    $test=if(Can-Repair){Invoke-Bounded $script:Docker @('run','--rm','hello-world') 90}elseif(!$script:Dry -and $script:Mode -eq 'Verify'){Invoke-Bounded $script:Docker @('run','--rm','--pull=never','hello-world') 90}else{@{ok=$false;error='test-container-not-run-in-read-only-mode';code=$null;output=''}}
    Action 'Docker test container' $test; if($test.ok -and $test.output -notmatch 'Hello from Docker'){ $test.ok=$false;$test.error='unexpected-test-output' }
    Report DockerEngine $test '\d+\.\d+\.\d+' 'Yes' 'Yes';if($info.output -match '\d+\.\d+\.\d+'){$script:Health.DockerEngine.version=$Matches[0]}
    $script:ContainerVerified=$test.ok
    $script:Health.DockerDesktop.runtimeVerified=$test.ok;$script:Health.DockerDesktop.error=$test.error
  }else{if($info.ok){$info.ok=$false;$info.error='unverified-local-docker-context'};Report DockerEngine $info}
}
function Phase-Git {
  $g=Find-Tool 'git.exe';if(!$g){Install-Winget 'Git.Git';$g=Find-Tool 'git.exe'}
  Report Git (Invoke-Bounded $g @('--version'))
  $head=Invoke-Bounded $g @('rev-parse','--verify','HEAD')
  $remote=Invoke-Bounded $g @('remote','get-url','origin')
  $correct=$remote.ok -and $remote.output.Trim() -eq 'https://github.com/Ir786106/Orient-Plus-Pharmacy.git'
  $script:Health.Git.configured=if($head.ok -and $correct){'Yes'}else{'No'}
  if(!$head.ok){$script:Health.Git.error='local-HEAD-unverified; no checkout or index overwrite attempted'}
  if($correct -and (Can-Repair)){Action 'Git read-only remote branch reachability' (Invoke-Bounded $g @('ls-remote','--heads','origin','development/v8-service-preview') 25)}
}
function Phase-Node {
  $script:Node=Find-Tool 'node.exe';$script:Npm=Find-Tool 'npm.cmd'
  if(!$script:Node){Install-Winget 'OpenJS.NodeJS.LTS';$script:Node=Find-Tool 'node.exe';$script:Npm=Find-Tool 'npm.cmd'}
  Report Node (Invoke-Bounded $script:Node @('--version'));Report npm (Invoke-Bounded $script:Npm @('--version'))
  if($script:Health.Node.version -and [version]$script:Health.Node.version -lt [version]'22.0.0'){Block Node 'Node-22-or-newer-required-for-Firebase-tools';$script:Npm=$null}
}
function Install-FlutterSdk {
  if(!(Can-Repair)){return}
  if(!$script:FlutterInstallRoot){Action 'Flutter SDK fallback' @{ok=$false;error='no-verified-space-free-development-folder';code=$null};return}
  $where=[IO.Path]::GetFullPath($script:FlutterInstallRoot)
  if($where -match '\s' -or [Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString() -ne 'X64'){Action 'Flutter SDK fallback' @{ok=$false;error='requires-space-free-approved-x64-directory';code=$null};return}
  $drive=Get-PSDrive -Name ([IO.Path]::GetPathRoot($where).Substring(0,1)) -ErrorAction SilentlyContinue
  if(!$drive -or $drive.Free -lt 12GB){Action 'Flutter SDK fallback' @{ok=$false;error='insufficient-verified-disk-space';code=$null};return}
  $dest=Join-Path $where 'flutter-3.47.2';if(Test-Path $dest){Action 'Flutter SDK fallback' @{ok=$false;error='existing-fallback-preserved';code=$null};return}
  $curl=Find-Tool 'curl.exe';$tar=Find-Tool 'tar.exe'
  $manifestArgs=@('--fail','--silent','--show-error','--location','--max-time','15','https://storage.googleapis.com/flutter_infra_release/releases/releases_windows.json')
  $m=Invoke-Bounded $curl $manifestArgs 20;Action 'Official Flutter archive manifest' $m
  if(!$m.ok -and $m.error -eq 'timeout'){ $m=Invoke-Bounded $curl $manifestArgs 20;Action 'Official Flutter archive manifest bounded retry' $m }
  if(!$m.ok -or !$tar){return}
  try{$manifest=$m.output.Trim()|ConvertFrom-Json;$release=@($manifest.releases|Where-Object {$_.version -eq '3.47.2' -and $_.channel -eq 'stable' -and $_.archive -match '^stable/windows/flutter_windows_[0-9.]+-stable\.zip$' -and $_.sha256 -match '^[0-9a-fA-F]{64}$'})|Select-Object -First 1;if(!$release){throw 'missing'}}catch{Action 'Flutter archive selection' @{ok=$false;error='pinned-release-not-in-official-manifest';code=$null};return}
  $null=New-Item -ItemType Directory -Force -Path $where
  $stage=Join-Path $where ('download-'+[guid]::NewGuid().ToString('N'));$null=New-Item -ItemType Directory -Path $stage
  $zip=Join-Path $stage 'sdk.zip'
  $dl=Invoke-Bounded $curl @('--fail','--silent','--show-error','--location','--max-time','600','--output',$zip,('https://storage.googleapis.com/flutter_infra_release/releases/'+$release.archive)) 620
  Action 'Flutter SDK download' $dl;if(!$dl.ok){return}
  if((Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash -ne $release.sha256){Action 'Flutter ZIP integrity' @{ok=$false;error='checksum-mismatch';code=$null};return}
  $unpack=Invoke-Bounded $tar @('-xf',$zip,'-C',$stage) 300;Action 'Flutter SDK extraction' $unpack
  if($unpack.ok -and (Test-Path (Join-Path $stage 'flutter/bin/flutter.bat'))){Move-Item -LiteralPath (Join-Path $stage 'flutter') -Destination $dest -ErrorAction Stop;Add-ProcessPath (Join-Path $dest 'bin')}
}
function Phase-Flutter {
  $fallback=if($script:FlutterInstallRoot){Join-Path $script:FlutterInstallRoot 'flutter-3.47.2/bin/flutter.bat'}
  $script:Flutter=Find-Tool 'flutter.bat' @($fallback, 'C:\flutter\sdk\flutter\bin\flutter.bat')
  $r=$null
  if($script:Flutter){
    $lockfile=Join-Path (Split-Path $script:Flutter) 'cache/lockfile'
    if(Test-Path -LiteralPath $lockfile -PathType Leaf){
      try{$lock=[IO.File]::Open($lockfile,[IO.FileMode]::Open,[IO.FileAccess]::ReadWrite,[IO.FileShare]::ReadWrite);$lock.Dispose()}
      catch [UnauthorizedAccessException]{$r=@{ok=$false;error='flutter-cache-permission-blocked';code=$null;output=''}}
      catch [IO.IOException]{$r=@{ok=$false;error='flutter-cache-lock-or-IO-blocked';code=$null;output=''}}
    }
  }
  if(!$r){$r=Invoke-Bounded $script:Flutter @('--version') 35}
  if(!$r.ok -and (Can-Repair)){Install-FlutterSdk;$script:Flutter=Find-Tool 'flutter.bat' @($fallback,$script:Flutter);if($script:Flutter -eq $fallback -and (Test-Path $fallback)){$r=Invoke-Bounded $script:Flutter @('--version') 90}}
  Report Flutter $r 'Flutter \d+\.\d+\.\d+'
  if($r.ok){Add-ProcessPath (Split-Path $script:Flutter);$env:FLUTTER_ROOT=Split-Path (Split-Path $script:Flutter);$doc=Invoke-Bounded $script:Flutter @('doctor','-v') 90;Action 'Flutter doctor' $doc;Action 'Flutter devices' (Invoke-Bounded $script:Flutter @('devices') 45)}
  $dartPath=if($script:Flutter){Join-Path (Split-Path $script:Flutter) 'cache/dart-sdk/bin/dart.exe'}
  $script:Dart=Find-Tool 'dart.exe' @($dartPath,'C:\flutter\sdk\flutter\bin\cache\dart-sdk\bin\dart.exe')
  Report Dart (Invoke-Bounded $script:Dart @('--version'))
}
function Phase-Android {
  $sdk=if($env:ANDROID_SDK_ROOT){$env:ANDROID_SDK_ROOT}elseif($env:ANDROID_HOME){$env:ANDROID_HOME}else{Join-Path $env:LOCALAPPDATA 'Android/Sdk'}
  $adb=Find-Tool 'adb.exe' @((Join-Path $sdk 'platform-tools/adb.exe'))
  $java=Invoke-Bounded (Find-Tool 'java.exe') @('-version');Report Java $java
  $r=Invoke-Bounded $adb @('version');Report AndroidSDK $r
  $mgr=Find-Tool 'sdkmanager.bat' @((Join-Path $sdk 'cmdline-tools/latest/bin/sdkmanager.bat'))
  if(!$r.ok -and $mgr -and (Can-Repair) -and $java.ok){Action 'Android platform-tools install (no license bypass)' (Invoke-Bounded $mgr @('--install','platform-tools') 180);Report AndroidSDK (Invoke-Bounded (Find-Tool 'adb.exe' @((Join-Path $sdk 'platform-tools/adb.exe'))) @('version'))}
  $sdkList=if($mgr -and $java.ok){Invoke-Bounded $mgr @('--list_installed') 35}else{@{ok=$false;code=$null;error='sdkmanager-or-java-unavailable';output=''}}
  Action 'Android installed package inventory' $sdkList
  $script:Health.AndroidSDK.configured=if($script:Health.AndroidSDK.runtimeVerified -and $java.ok -and $sdkList.ok -and $sdkList.output -match 'platforms;android-\d+' -and $sdkList.output -match 'build-tools;\d+\.\d+'){'Yes'}else{'Unknown'}
}
function Phase-WindowsBuild {
  $vs=Find-Tool 'vswhere.exe' @((Join-Path 'C:\Program Files (x86)' 'Microsoft Visual Studio/Installer/vswhere.exe'))
  $r=Invoke-Bounded $vs @('-latest','-products','*','-requires','Microsoft.VisualStudio.Component.VC.Tools.x86.x64','-property','installationVersion')
  if($r.ok -and $r.output -notmatch '\d+\.\d+'){ $r.ok=$false;$r.error='C++-workload-not-verified' }
  Report VisualStudio $r
  # Existing VS is not modified without a verified supported installer/workload and owner license acceptance.
}


