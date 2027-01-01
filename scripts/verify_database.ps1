param([switch]$ConfirmDisposableLocal)
. "$PSScriptRoot/dev_common.ps1"
if (-not $ConfirmDisposableLocal) { throw 'Explicit disposable local confirmation required.' }
Push-Location $ProjectRoot
try {
    Assert-LocalConfig; Assert-LocalDocker
    $cli = Get-Supabase
    Assert-RunningLocalSupabase $cli
    Invoke-Checked $cli @('db','lint','--local','--level','error')
    $tests = @(
        'supabase/tests/phase5/phase5.test.sql',
        'supabase/tests/phase5b/security.test.sql',
        'supabase/tests/phase5b/procurement.test.sql',
        'supabase/tests/phase8/identity_registry.test.sql',
        'supabase/tests/phase8/canonical_native_lineage.test.sql'
    )
    $discovered = @(Get-ChildItem supabase/tests -Recurse -File | Where-Object { $_.Extension -in '.sql','.pg' })
    if ($discovered.Count -ne $tests.Count) { throw 'Database test manifest changed; review and update explicit test runner.' }
    foreach ($test in $tests) {
        if (-not (Test-Path -LiteralPath $test -PathType Leaf)) { throw "Missing database test: $test" }
        Invoke-Checked $cli @('test','db',$test,'--local')
    }
} finally { Pop-Location }
