. "$PSScriptRoot/dev_common.ps1"
$failed = $false
foreach ($name in @('flutter.bat','dart.exe','docker.exe','supabase.exe','firebase.cmd','psql.exe','node.exe')) {
    $path = Find-Executable $name
    if ($path) { Write-Host "$name : $path" } else { Write-Host "$name : not on PATH" }
}
try {
    $flutter = Get-Flutter
    $lock = Join-Path (Split-Path $flutter) 'cache/lockfile'
    if (-not (Test-Path -LiteralPath $lock)) { throw 'Flutter cache lockfile absent; SDK initialization required.' }
    $handle = [IO.File]::Open($lock,'Open','ReadWrite','ReadWrite'); $handle.Dispose()
    Write-Host 'Flutter cache lockfile is accessible (no modification).'
} catch { Write-Warning "Flutter diagnostic: $($_.Exception.Message)"; $failed = $true }
try { $dart = Get-Dart; Invoke-Checked $dart @('--version') } catch { Write-Warning $_.Exception.Message; $failed = $true }
try { Assert-LocalConfig; Assert-LocalDocker } catch { Write-Warning $_.Exception.Message; $failed = $true }
try { $cli = Get-Supabase; Invoke-Checked $cli @('--version') } catch { Write-Warning $_.Exception.Message; $failed = $true }
if ($failed) { exit 1 }; exit 0
