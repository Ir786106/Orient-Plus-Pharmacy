. "$PSScriptRoot/dev_common.ps1"
Push-Location $ProjectRoot
try {
    $dart = Get-Dart
    foreach ($suite in Get-ChildItem scripts/smoke*.dart | Sort-Object Name) { Invoke-Checked $dart @($suite.FullName) }
    Invoke-Checked $dart @('--suppress-analytics','analyze','packages/core/lib')
    Invoke-Checked $dart @('scripts/check_backend_sql.dart')
} finally { Pop-Location }

