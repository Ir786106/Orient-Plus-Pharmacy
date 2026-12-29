param([Parameter(Mandatory=$true)][ValidateSet('admin_app','customer_app')][string]$App)
. "$PSScriptRoot/dev_common.ps1"
Push-Location $ProjectRoot
try {
    Assert-LocalConfig; Assert-LocalDocker
    $cli = Get-Supabase; Assert-RunningLocalSupabase $cli
    if ($env:SUPABASE_PUBLISHABLE_KEY -notmatch '^sb_publishable_[A-Za-z0-9_-]+$') { throw 'Provide the local publishable key via environment; never use a service-role key.' }
    # Do not enable connected UI until the local runtime tests pass.
    Invoke-Checked $cli @('test','db','--local')
    $flutter = Get-Flutter
    Push-Location (Join-Path $ProjectRoot "apps/$App")
    try { Invoke-Checked $flutter @('run','-d','chrome','-t','lib/connected_main.dart','--dart-define=ORIENT_BACKEND_MODE=local','--dart-define=SUPABASE_URL=http://127.0.0.1:54321',"--dart-define=SUPABASE_PUBLISHABLE_KEY=$env:SUPABASE_PUBLISHABLE_KEY") } finally { Pop-Location }
} finally { Pop-Location }
