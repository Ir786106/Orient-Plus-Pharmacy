param([switch]$ConfirmDisposableLocal)
. "$PSScriptRoot/dev_common.ps1"
if (-not $ConfirmDisposableLocal) { throw 'Explicit disposable local confirmation required.' }
Push-Location $ProjectRoot
try {
    Assert-LocalConfig; Assert-LocalDocker
    $cli = Get-Supabase
    Assert-RunningLocalSupabase $cli
    Invoke-Checked $cli @('db','lint','--local','--level','error')
    Invoke-Checked $cli @('test','db','--local')
} finally { Pop-Location }
