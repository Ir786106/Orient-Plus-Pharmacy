# Requires PowerShell 7.4+. Child output stays in memory; reports never contain raw output.
function Find-Tool($name,[string[]]$candidates=@()) {
  foreach($p in $candidates){if($p -and (Test-Path -LiteralPath $p -PathType Leaf)){return $p}}
  $c=Get-Command $name -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
  if($c){return $c.Source}
}
function Invoke-Bounded([string]$exe,[string[]]$argv=@(),[int]$seconds=15,[string]$cwd=$script:Root) {
  if(!$exe){return @{ok=$false;code=$null;error='not-found';output=''}}
  $p=[Diagnostics.Process]::new();$i=$p.StartInfo
  $i.UseShellExecute=$false;$i.CreateNoWindow=$true;$i.RedirectStandardOutput=$true;$i.RedirectStandardError=$true;$i.WorkingDirectory=$cwd
  if([IO.Path]::GetExtension($exe) -in '.cmd','.bat'){
    $items=@($exe)+$argv
    if(@($items|Where-Object {$_ -match '[%"!^&|<>\r\n]'}).Count){return @{ok=$false;code=$null;error='unsafe-batch-argument';output=''}}
    $i.FileName=$env:ComSpec;$i.Arguments='/d /s /c "'+(($items|ForEach-Object {'"'+$_+'"'}) -join ' ')+'"'
  }else{$i.FileName=$exe;foreach($a in $argv){$i.ArgumentList.Add($a)}}
  try{
    $null=$p.Start();$o=$p.StandardOutput.ReadToEndAsync();$e=$p.StandardError.ReadToEndAsync()
    if(!$p.WaitForExit($seconds*1000)){try{$p.Kill($true)}catch{};return @{ok=$false;code=$null;error='timeout';output=''}}
    if(!$o.Wait(3000) -or !$e.Wait(3000)){return @{ok=$false;code=$null;error='output-timeout';output=''}}
    $raw=($o.Result+[Environment]::NewLine+$e.Result).Replace([string][char]0,'');$code=$p.ExitCode
    $err=if($code -eq 0){''}elseif($raw -match '(?i)access is denied|permission denied|EACCES|EPERM|0x80070005|forbidden by its access permissions'){'permission-blocked'}elseif($raw -match '(?i)ENOTFOUND|ETIMEDOUT|ECONNREFUSED|EAI_AGAIN|certificate|network is unreachable'){'network-or-TLS-blocked'}elseif($raw -match '(?i)unknown (option|flag|command)|invalid command line option|unrecognized option'){'unsupported-command'}elseif($raw -match '(?i)cannot connect to the docker daemon|failed to connect|docker_engine|dockerDesktopLinuxEngine'){'engine-unavailable'}else{'nonzero-exit'}
    return @{ok=($code -eq 0);code=$code;error=$err;output=$raw}
  }catch{$err=if($_.Exception.ToString() -match '(?i)access.*denied|permission|0x80070005'){'permission-blocked'}else{'process-start-failed'};return @{ok=$false;code=$null;error=$err;output=''}}finally{$p.Dispose()}
}
function Report($name,$r,[string]$pattern='(?<!\d)\d+\.\d+(?:\.\d+)?\b',[string]$running='Not applicable',[string]$configured='Unknown') {
  $version=if($r.ok -and $r.output -match $pattern){$Matches[0]}else{$null}
  $script:Health[$name]=[ordered]@{installed=if($r.error -eq 'not-found'){'No'}elseif($r.ok){'Yes'}else{'Unknown'};configured=$configured;running=$running;runtimeVerified=[bool]$r.ok;version=$version;error=$r.error;exitCode=$r.code}
}
function Block($name,$reason){Report $name @{ok=$false;error=$reason;code=$null;output=''}}
function Action($label,$result){
  $script:Actions.Add([ordered]@{action=$label;ok=[bool]$result.ok;error=$result.error;exitCode=$result.code})
  Write-Host ("  {0}: {1}" -f $label,$(if($result.ok){'OK'}else{$result.error}))
}
function Can-Repair{$script:Repair -and !$script:Dry}
function Assert-Target{
  $c=Get-Content -Raw -LiteralPath (Join-Path $script:Root 'supabase/config.toml')
  if($c -notmatch '(?m)^project_id\s*=\s*"orient-plus-pharmacy-local"\s*$' -or $c -notmatch '(?m)^port\s*=\s*54321\s*$' -or $c -notmatch '(?m)^port\s*=\s*54322\s*$' -or $c -notmatch '(?m)^port\s*=\s*54323\s*$' -or (Test-Path (Join-Path $script:Root 'supabase/.temp/project-ref')) -or $env:DOCKER_HOST -or $env:DOCKER_CONTEXT){throw 'unsafe-local-target'}
}
function Local-Docker{
  if($env:DOCKER_HOST -or $env:DOCKER_CONTEXT){return $false}
  $ctx=Invoke-Bounded $script:Docker @('context','show');if(!$ctx.ok){return $false}
  $name=$ctx.output.Trim();if($name -notmatch '^[a-zA-Z0-9_.-]+$'){return $false}
  $ep=Invoke-Bounded $script:Docker @('context','inspect',$name,'--format','{{.Endpoints.docker.Host}}')
  return ($ep.ok -and $ep.output.Trim() -match '^npipe:/{2,4}\.[/\\]pipe[/\\]docker(_engine|DesktopLinuxEngine)$')
}
function Save-Checkpoint($phase){
  if($script:Dry -or $script:Mode -eq 'Audit'){return}
  $data=[ordered]@{schema=2;mode=$script:Mode;timestamp=(Get-Date).ToUniversalTime().ToString('o');lastPhase=$phase;adminPrerequisiteStatus=$script:AdminPrerequisiteStatus;nextPhase=if($script:AdminPrerequisiteStatus -eq 'RestartRequired'){'RebootThenRevalidate'}else{'RevalidateOnResume'};health=$script:Health;actions=@($script:Actions.ToArray());acceptance=$script:Acceptance}
  $json=$data|ConvertTo-Json -Depth 8
  foreach($f in 'environment-state.json','environment-health.json'){$tmp=Join-Path $script:Local ($f+'.tmp');[IO.File]::WriteAllText($tmp,$json);[IO.File]::Move($tmp,(Join-Path $script:Local $f),$true)}
  $log=Join-Path $script:Local 'environment-logs/latest.json';[IO.File]::WriteAllText($log+'.tmp',$json);[IO.File]::Move($log+'.tmp',$log,$true)
}
function Install-Winget($id){
  if(!(Can-Repair)){return}
  $w=Find-Tool 'winget.exe';$probe=Invoke-Bounded $w @('--version');Action 'winget availability' $probe
  if(!$probe.ok){return}
  # No agreement bypass, forced upgrade, elevation or uninstall.
  $r=Invoke-Bounded $w @('install','--id',$id,'--exact','--source','winget','--scope','user','--disable-interactivity') 240
  Action "winget install $id" $r
}
function Add-ProcessPath($dir){if($dir -and (Test-Path -LiteralPath $dir -PathType Container) -and ($env:PATH -split ';') -notcontains $dir){$env:PATH="$dir;$env:PATH"}}
function Npm-Install($package,$range){
  if(!(Can-Repair) -or !$script:Npm){return}
  $prefix=Join-Path $script:Local 'node-tools';$cache=Join-Path $script:Local 'npm-cache'
  $common=@('--registry','https://registry.npmjs.org/','--cache',$cache,'--fetch-retries=0','--fetch-timeout=10000')
  $meta=Invoke-Bounded $script:Npm (@('view',"$package@$range",'version','--json')+$common) 25;Action "$package registry metadata" $meta
  if(!$meta.ok){return}
  try{$versions=@($meta.output.Trim()|ConvertFrom-Json);$v=[string]$versions[-1];if($v -notmatch '^\d+\.\d+\.\d+$'){throw 'invalid-version'}}catch{Action "$package version resolution" @{ok=$false;error='unrecognized-stable-version';code=$null};return}
  $null=New-Item -ItemType Directory -Force -Path $prefix
  $r=Invoke-Bounded $script:Npm (@('install','--prefix',$prefix,'--save-dev','--save-exact','--no-audit','--no-fund',"$package@$v")+$common) 240
  Action "$package pinned project-local install $v" $r
}


