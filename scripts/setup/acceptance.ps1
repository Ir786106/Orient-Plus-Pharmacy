# Pure current-run evidence decisions. A successful environment exit is not
# permission to activate production authentication, deploy, or publish.
function Get-SetupAcceptance($health,$actions,[string]$adminStatus,[bool]$readOnly){
  $environment=@('Windows','WSL','Linux','WSL2','DockerCLI','DockerDesktop','DockerEngine','DockerCompose','Git','Node','npm','Flutter','Dart','Java','AndroidSDK','VisualStudio','SupabaseCLI','FirebaseCLI','FlutterFireCLI','Python','LocalTarget','FirebaseClientConfig','FlutterDependencies')
  $services=@('LocalSupabase','LocalPostgreSQL','SupabaseAuth','SupabaseREST','SupabaseStorage','SupabaseStudio')
  function Missing($names){@($names|Where-Object {!$health.Contains($_) -or $health[$_].runtimeVerified -ne $true})}
  function Passed($name){$last=@($actions|Where-Object {$_.action -eq $name})|Select-Object -Last 1;return ($null -ne $last -and $last.ok -eq $true)}
  $missing=@(Missing $environment)
  if($health.Contains('Git') -and $health.Git.configured -ne 'Yes'){$missing+= 'GitCheckout'}
  if($health.Contains('AndroidSDK') -and $health.AndroidSDK.configured -ne 'Yes'){$missing+= 'AndroidConfiguration'}
  if($health.Contains('Python') -and $health.Python.configured -ne 'Yes'){$missing+= 'PythonVenv'}
  $phaseErrors=@($actions|Where-Object {$_.action -match '^Phase ' -and !$_.ok})
  $pendingRestart=$adminStatus -eq 'RestartRequired'
  $environmentReady= !$readOnly -and !$pendingRestart -and $adminStatus -notin 'Blocked','DeclinedOrUnavailable' -and $missing.Count -eq 0 -and $phaseErrors.Count -eq 0
  $serviceMissing=@(Missing $services)
  $db=(Passed 'Disposable DB lint and nested pgTAP suites') -and (Passed 'Actual local concurrency suite') -and $serviceMissing.Count -eq 0
  $emulator=$health.Contains('FirebaseEmulator') -and $health.FirebaseEmulator.runtimeVerified -eq $true
  $app=$health.Contains('Application') -and $health.Application.runtimeVerified -eq $true -and (Passed 'Flutter analyze') -and (Passed 'Flutter tests')
  $state=if($readOnly){'AuditOnly'}elseif($environmentReady){'EnvironmentComplete'}elseif($pendingRestart -or $adminStatus -in 'Blocked','DeclinedOrUnavailable' -or @($health.Values|Where-Object {$_.error -match 'permission-blocked|process-start-failed'}).Count){'EnvironmentBlocked'}else{'EnvironmentPartial'}
  [ordered]@{
    status=$state;exitCode=if($environmentReady){0}elseif($state -eq 'EnvironmentBlocked'){2}else{1}
    environmentReady=$environmentReady;missingEnvironment=@($missing);restartRequired=$pendingRestart;adminPrerequisiteStatus=$adminStatus
    localServicesReady=(!$pendingRestart -and $serviceMissing.Count -eq 0);missingServices=@($serviceMissing)
    databaseLocalSecurityAndConcurrencyVerified=$db;firebaseDemoEmulatorSmokeVerified=$emulator
    syntheticWebBuildAndTestsVerified=$app
    authenticationAcceptance='NotAccepted';fullApplicationAcceptance='NotAccepted';nativeReleaseAcceptance='NotAccepted'
  }
}

