. "$PSScriptRoot/dev_common.ps1"
$flutter = Get-Flutter
Invoke-Checked $flutter @('--version')
Invoke-Checked $flutter @('doctor','-v')
foreach ($app in @('admin_app','customer_app')) {
    Push-Location (Join-Path $ProjectRoot "apps/$app")
    try {
        Invoke-Checked $flutter @('pub','get')
        Invoke-Checked $flutter @('analyze')
        Invoke-Checked $flutter @('test')
        Invoke-Checked $flutter @('build','web')
        Invoke-Checked $flutter @('build','web','-t','lib/connected_main.dart')
    } finally { Pop-Location }
}
