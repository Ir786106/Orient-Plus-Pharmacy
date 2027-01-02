param([switch]$RunRegression,[switch]$ConfirmDisposableLocal)
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
Push-Location $root
try {
    Write-Host 'Read-only setup preflight (no installation, elevation, reset or hosted access).'
    & node scripts/environment_audit.mjs
    $ready=$LASTEXITCODE -eq 0
    if ($RunRegression) {
        & ./scripts/run_regression_tests.ps1
        if ($LASTEXITCODE -ne 0) { throw 'Regression failed.' }
        & node --test scripts/native_build.test.mjs scripts/release_policy.test.mjs scripts/firebase_registration.test.mjs scripts/public_site.test.mjs scripts/environment_audit.test.mjs
        if ($LASTEXITCODE -ne 0) { throw 'Node regression failed.' }
    }
    if ($ConfirmDisposableLocal) {
        if (-not $ready) { throw 'Local backend readiness failed. No service started.' }
        # Existing helpers revalidate local project, named pipe, no link, and loopback ports.
        & ./scripts/start_local_backend.ps1 -ConfirmDisposableLocal
        & ./scripts/verify_database.ps1 -ConfirmDisposableLocal
        # Start and pgTAP only. Do not launch application or declare connected acceptance:
        # separate real Auth, concurrency, provider mapping and MFA gates remain required.
        Write-Host 'Local database suite finished. Connected access remains gated.'
    }
    if (-not $ready) { exit 1 }
} finally { Pop-Location }
