# Phases 09-15: local-only dependencies, project config, services and tests.
function Phase-Supabase {
  $bin=Join-Path $script:Local 'node-tools/node_modules/.bin/supabase.cmd'
  $script:Supabase=Find-Tool 'supabase.exe' @($bin,(Join-Path $script:Root 'node_modules/.bin/supabase.cmd'))
  $r=Invoke-Bounded $script:Supabase @('--version')
  if(!$script:Supabase -and (Can-Repair)){Npm-Install 'supabase' '2';$script:Supabase=Find-Tool 'supabase.exe' @($bin);$r=Invoke-Bounded $script:Supabase @('--version')}
  Report SupabaseCLI $r;if($r.ok){Action 'Supabase CLI help' (Invoke-Bounded $script:Supabase @('--help'))}
}
function Phase-Firebase {
  $bin=Join-Path $script:Local 'node-tools/node_modules/.bin/firebase.cmd'
  $script:Firebase=Find-Tool 'firebase.cmd' @($bin)
  $r=Invoke-Bounded $script:Firebase @('--version')
  if(!$script:Firebase -and (Can-Repair)){Npm-Install 'firebase-tools' 'latest';$script:Firebase=Find-Tool 'firebase.cmd' @($bin);$r=Invoke-Bounded $script:Firebase @('--version')}
  Report FirebaseCLI $r
  if($r.ok){
    $l=Invoke-Bounded $script:Firebase @('login:list','--json') 20;Action 'Firebase account session (redacted)' $l
    if($l.ok -and $script:Mode -ne 'Audit' -and !$script:Dry){
      $p=Invoke-Bounded $script:Firebase @('projects:list','--json') 40;Action 'Firebase project list (read-only)' $p
      if($p.ok -and $p.output -match '"projectId"\s*:\s*"orient-plus-pharmacy"'){
        $a=Invoke-Bounded $script:Firebase @('apps:list','--project','orient-plus-pharmacy','--json') 40;Action 'Firebase app registrations (read-only)' $a
        $script:Health.FirebaseCLI.configured=if($a.ok -and $a.output.Contains('1:1001206271923:android:e229d50c208ace1a2685c6') -and $a.output.Contains('1:1001206271923:ios:bdc54f3e3e9805b92685c6') -and $a.output.Contains('1:1001206271923:web:19707c153ba368222685c6')){'Yes'}else{'Unknown'}
      }
    }
  }
}
function Phase-FlutterFire {
  $p=Join-Path $env:LOCALAPPDATA 'Pub/Cache/bin/flutterfire.bat';$local=Join-Path $script:Local 'pub-cache/bin/flutterfire.bat'
  $ff=Find-Tool 'flutterfire.bat' @($local,$p);$r=Invoke-Bounded $ff @('--version') 35
  if(!$ff -and (Can-Repair) -and $script:Health.Dart.runtimeVerified){
    $old=$env:PUB_CACHE;try{$env:PUB_CACHE=Join-Path $script:Local 'pub-cache';Action 'FlutterFire CLI activation in private project cache' (Invoke-Bounded $script:Dart @('pub','global','activate','flutterfire_cli') 180);$ff=Find-Tool 'flutterfire.bat' @($local);$r=Invoke-Bounded $ff @('--version') 35}finally{$env:PUB_CACHE=$old}
  }
  Report FlutterFireCLI $r
  # Do not invoke configure: even noninteractive mode can create missing registrations/native files.
  # The reviewed offline validator is the only enabled config path until runner/SDK reconciliation.
}
function Phase-Python {
  $p=Find-Tool 'python.exe' @((Join-Path $env:LOCALAPPDATA 'Programs/Python/Python312/python.exe'))
  $r=Invoke-Bounded $p @('--version')
  if(!$r.ok -and (!$p -or $p -match '\\WindowsApps\\') -and (Can-Repair)){
    Install-Winget 'Python.Python.3.12'
    $p=Find-Tool 'python.exe' @((Join-Path $env:LOCALAPPDATA 'Programs/Python/Python312/python.exe'));$r=Invoke-Bounded $p @('--version')
  }
  Report Python $r
  if($r.ok -and !$script:Dry -and $script:Mode -ne 'Audit'){
    $venv=Join-Path $script:Local 'ai-venv';$vpy=Join-Path $venv 'Scripts/python.exe'
    if(!(Test-Path $venv) -and (Can-Repair)){Action 'Create isolated Python venv' (Invoke-Bounded $p @('-m','venv',$venv) 120)}
    $vv=Invoke-Bounded (Find-Tool 'no-such-orient-python.exe' @($vpy)) @('--version');Action 'Python venv runtime' $vv
    $script:Health.Python.configured=if($vv.ok){'Yes'}else{'Unknown'}
    # No reviewed AI dependency lock or runnable service entry in this checkpoint.
  }
  Block AIService 'no-reviewed-runnable-service-or-dependency-lock'
}
function Phase-Project {
  try{Assert-Target;$script:TargetSafe=$true}catch{$script:TargetSafe=$false}
  Report LocalTarget @{ok=$script:TargetSafe;error=if($script:TargetSafe){''}else{'unsafe-local-target'};code=$null;output=''} '' 'Not applicable' $(if($script:TargetSafe){'Yes'}else{'No'})
  if($script:Node -and !$script:Dry -and $script:Mode -ne 'Audit'){
    $argsList=@('scripts/firebase_registration.mjs');if($script:Mode -eq 'Verify'){$argsList+='--check'}
    $r=Invoke-Bounded $script:Node $argsList 20;Action 'Offline Firebase client config reconciliation' $r
    Report FirebaseClientConfig $r '' 'Not applicable' $(if($r.ok){'Yes'}else{'Unknown'})
  }else{Block FirebaseClientConfig 'offline-config-write-not-run-in-read-only-mode'}
  if($script:Health.Flutter.runtimeVerified -and !$script:Dry -and $script:Mode -ne 'Audit'){
    $app=Join-Path $script:Root 'apps/orient_plus_app'
    $pubArgs=@('pub','get');if($script:Mode -eq 'Verify'){$pubArgs+='--offline'}
    $r=Invoke-Bounded $script:Flutter $pubArgs 180 $app;Action 'Unified Flutter dependency resolution' $r
    Report FlutterDependencies $r '' 'Not applicable' $(if($r.ok){'Yes'}else{'Unknown'})
  }else{Block FlutterDependencies 'Flutter-runtime-or-repair-mode-unavailable'}
}
function Read-LocalStatus {
  $r=Invoke-Bounded $script:Supabase @('status','--output','json') 20
  if(!$r.ok){return $null}
  try{$s=$r.output.Trim()|ConvertFrom-Json;$api=[uri]$s.API_URL;$db=[uri]$s.DB_URL;$studio=[uri]$s.STUDIO_URL
    if($api.Scheme -ne 'http' -or $api.Host -ne '127.0.0.1' -or $api.Port -ne 54321 -or $db.Host -ne '127.0.0.1' -or $db.Port -ne 54322 -or $studio.Host -ne '127.0.0.1' -or $studio.Port -ne 54323){return $null}
    return $s
  }catch{return $null}
}
function Test-LocalHttp($url,$key=''){
  try{$h=@{};if($key){$h.apikey=$key};$r=Invoke-WebRequest -Uri $url -Headers $h -NoProxy -MaximumRedirection 0 -TimeoutSec 8 -SkipHttpErrorCheck;return ($r.StatusCode -ge 200 -and $r.StatusCode -lt 300)}catch{return $false}
}
function Test-LoopbackBindings {
  $list=Invoke-Bounded $script:Docker @('ps','-a','--filter','name=orient-plus-pharmacy-local','--format','{{.Names}}')
  if(!$list.ok){return $false}
  $names=@($list.output.Trim() -split '\r?\n'|Where-Object {$_ -match '^supabase_[a-z_]+_orient-plus-pharmacy-local$'})
  if(!$names.Count -or $names -notcontains 'supabase_db_orient-plus-pharmacy-local'){return $false}
  foreach($n in $names){
    $p=Invoke-Bounded $script:Docker @('inspect','--format','{{json .HostConfig.PortBindings}}',$n)
    if(!$p.ok){return $false}
    try{$ports=$p.output.Trim()|ConvertFrom-Json -AsHashtable;foreach($port in $ports.Keys){foreach($binding in $ports[$port]){if($binding.HostIp -notin '127.0.0.1','::1'){return $false}}}}catch{return $false}
  }
  return $true
}
function Test-OwnedStack {
  try{$marker=Get-Content -Raw -LiteralPath (Join-Path $script:Local 'owned-stack.json')|ConvertFrom-Json
    $id=Invoke-Bounded $script:Docker @('inspect','--format','{{.Id}}','supabase_db_orient-plus-pharmacy-local')
    return ($marker.project -eq 'orient-plus-pharmacy-local' -and $marker.network -eq 'orient-plus-pharmacy-loopback' -and $marker.databaseId -match '^[a-f0-9]{64}$' -and $id.ok -and $id.output.Trim() -eq $marker.databaseId)
  }catch{return $false}
}
function Phase-Services {
  foreach($n in 'LocalSupabase','LocalPostgreSQL','SupabaseAuth','SupabaseREST','SupabaseStorage','SupabaseStudio','FirebaseEmulator'){Block $n 'dependencies-or-explicit-local-gate-not-met'}
  if($script:TargetSafe -and $script:LocalEngine -and $script:Health.SupabaseCLI.runtimeVerified){
    $s=Read-LocalStatus
    if(!$s -and (Can-Repair) -and $script:ConfirmDisposableLocal -and $script:ContainerVerified){
      # Existing stopped or unidentified resources are preserved, not adopted or reset.
      $containers=Invoke-Bounded $script:Docker @('ps','-a','--filter','name=orient-plus-pharmacy-local','--format','{{.Names}}')
      $volumes=Invoke-Bounded $script:Docker @('volume','ls','--filter','name=orient-plus-pharmacy-local','--format','{{.Name}}')
      if($containers.ok -and $volumes.ok -and !$containers.output.Trim() -and !$volumes.output.Trim()){
        $network='orient-plus-pharmacy-loopback'
        $inspect=Invoke-Bounded $script:Docker @('network','inspect','--format','{{index .Options "com.docker.network.bridge.host_binding_ipv4"}}',$network)
        if(!$inspect.ok){Action 'Create project loopback Docker network' (Invoke-Bounded $script:Docker @('network','create','--driver','bridge','-o','com.docker.network.bridge.host_binding_ipv4=127.0.0.1',$network));$inspect=Invoke-Bounded $script:Docker @('network','inspect','--format','{{index .Options "com.docker.network.bridge.host_binding_ipv4"}}',$network)}
        if($inspect.ok -and $inspect.output.Trim() -eq '127.0.0.1'){
          $r=Invoke-Bounded $script:Supabase @('start','--network-id',$network) 600;Action 'Start confirmed new disposable local Supabase' $r
          $s=Read-LocalStatus
          if($r.ok -and $s){
            if(!(Test-LoopbackBindings)){Action 'Stop newly started stack with unverified port bindings' (Invoke-Bounded $script:Supabase @('stop') 90);$s=$null}
            else{$id=Invoke-Bounded $script:Docker @('inspect','--format','{{.Id}}','supabase_db_orient-plus-pharmacy-local');if($id.ok -and $id.output.Trim() -match '^[a-f0-9]{64}$'){[IO.File]::WriteAllText((Join-Path $script:Local 'owned-stack.json'),(@{project='orient-plus-pharmacy-local';network=$network;databaseId=$id.output.Trim()}|ConvertTo-Json -Compress))}}
          }
        }
      }else{Action 'Local Supabase start' @{ok=$false;error='existing-or-unverified-local-resources-preserved';code=$null}}
    }
    if($s -and (Test-LoopbackBindings)){
      $db=Invoke-Bounded $script:Docker @('exec','supabase_db_orient-plus-pharmacy-local','psql','-X','-U','postgres','-d','postgres','-Atqc','select 1') 20
      if($db.ok -and $db.output.Trim() -ne '1'){$db.ok=$false;$db.error='unexpected-query-output'}
      Report LocalPostgreSQL $db '' $(if($db.ok){'Yes'}else{'Unknown'}) 'Yes'
      $key=if($s.PUBLISHABLE_KEY){$s.PUBLISHABLE_KEY}else{$s.ANON_KEY}
      $endpoints=@{SupabaseAuth='http://127.0.0.1:54321/auth/v1/health';SupabaseREST='http://127.0.0.1:54321/rest/v1/';SupabaseStorage='http://127.0.0.1:54321/storage/v1/status';SupabaseStudio='http://127.0.0.1:54323/'}
      foreach($n in $endpoints.Keys){$ok=Test-LocalHttp $endpoints[$n] $(if($n -ne 'SupabaseStudio'){$key}else{''});Report $n @{ok=$ok;error=if($ok){''}else{'loopback-http-unverified'};code=$null;output=''} '' $(if($ok){'Yes'}else{'Unknown'}) 'Yes'}
      $ok=$db.ok -and @($endpoints.Keys|Where-Object {!$script:Health[$_].runtimeVerified}).Count -eq 0
      Report LocalSupabase @{ok=$ok;error=if($ok){''}else{'one-or-more-service-checks-failed'};code=$null;output=''} '' $(if($ok){'Yes'}else{'Unknown'}) 'Yes'
      if($script:ConfirmDisposableLocal -and (Can-Repair) -and $ok -and (Test-OwnedStack)){
        $shell=(Get-Process -Id $PID).Path
        Action 'Disposable DB lint and nested pgTAP suites' (Invoke-Bounded $shell @('-NoProfile','-File','scripts/verify_database.ps1','-ConfirmDisposableLocal') 360)
        Action 'Actual local concurrency suite' (Invoke-Bounded $shell @('-NoProfile','-File','scripts/test_inventory_concurrency.ps1','-ConfirmDisposableLocal') 180)
        # CI-only Auth/REST scripts intentionally remain CI-only. Do not spoof their guard.
      }
    }
  }
  if((Can-Repair) -and $script:Health.FirebaseCLI.runtimeVerified -and $script:Node){
    $r=Invoke-Bounded $script:Firebase @('emulators:exec','--only','auth','--project','demo-orient-plus-pharmacy','--config','firebase.emulator.json','node scripts/firebase_emulator_smoke.mjs') 180
    Action 'Firebase isolated demo Auth emulator smoke' $r
    Report FirebaseEmulator $r '' 'No' $(if($r.ok){'Yes'}else{'Unknown'})
  }
}
function Phase-Verify {
  $shell=(Get-Process -Id $PID).Path
  if(!$script:Dry -and $script:Mode -ne 'Audit'){
    if($script:Health.Dart.runtimeVerified){Action 'Dart regression and static SQL checks' (Invoke-Bounded $shell @('-NoProfile','-File','scripts/run_regression_tests.ps1') 300)}
    if($script:Node){Action 'Node regression' (Invoke-Bounded $script:Node @('--test','scripts/native_build.test.mjs','scripts/release_policy.test.mjs','scripts/firebase_registration.test.mjs','scripts/public_site.test.mjs','scripts/environment_audit.test.mjs') 120)}
    if($script:Health.FlutterDependencies.runtimeVerified){
      $app=Join-Path $script:Root 'apps/orient_plus_app'
      Action 'Flutter analyze' (Invoke-Bounded $script:Flutter @('analyze') 180 $app)
      Action 'Flutter tests' (Invoke-Bounded $script:Flutter @('test') 180 $app)
      $web=Invoke-Bounded $script:Flutter @('build','web') 360 $app
      $index=Join-Path $app 'build/web/index.html'
      if($web.ok -and (!(Test-Path -LiteralPath $index -PathType Leaf) -or (Get-Item -LiteralPath $index).Length -eq 0)){$web.ok=$false;$web.error='web-build-output-unverified'}
      Action 'Synthetic unified web build' $web
      Report Application $web '' 'No' 'Unknown'
      # Native exact-source artifact builder has its own Git and runner acceptance gates.
      if($web.ok -and $script:Health.Git.configured -eq 'Yes' -and $script:Health.VisualStudio.runtimeVerified -and (Can-Repair)){
        $status=Invoke-Bounded (Find-Tool 'git.exe') @('status','--porcelain')
        if($status.ok -and !$status.output.Trim()){Action 'Reviewed native Windows demo package' (Invoke-Bounded $script:Node @('scripts/native_build.mjs','unified','windows') 900)}
      }
      # Android artifact builder is intentionally Linux-only; exact-source native CI remains mandatory.
    }
  }
  if(!$script:Health.Contains('Application')){Block Application 'Flutter-dependencies-or-build-unverified'}
}


