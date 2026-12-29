param([switch]$ConfirmDisposableLocal)
. "$PSScriptRoot/dev_common.ps1"
if (-not $ConfirmDisposableLocal) { throw 'Explicit disposable local confirmation required. No hosted project is supported.' }
Push-Location $ProjectRoot
try {
    Assert-LocalConfig; Assert-LocalDocker
    $cli = Get-Supabase
    Write-Host 'Starting local Supabase only; output suppressed because it may contain keys.'
    & $cli start *> $null
    if ($LASTEXITCODE -ne 0) { throw 'Local Supabase startup failed. Inspect CLI locally without sharing credentials.' }
    Assert-RunningLocalSupabase $cli
} finally { Pop-Location }
