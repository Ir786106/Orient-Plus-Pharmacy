# Shared helper for Windows development. Do not print Supabase status or credentials.
$ErrorActionPreference = 'Stop'
$ProjectRoot = Split-Path -Parent $PSScriptRoot
function Find-Executable([string]$Name, [string[]]$Candidates = @()) {
    foreach ($candidate in $Candidates) { if ($candidate -and (Test-Path -LiteralPath $candidate -PathType Leaf)) { return $candidate } }
    $paths = @(& where.exe $Name 2>$null)
    if ($LASTEXITCODE -eq 0 -and $paths.Count -gt 0) { return $paths[0] }
    return $null
}
function Require-Executable([string]$Name, [string[]]$Candidates = @()) {
    $path = Find-Executable $Name $Candidates
    if (-not $path) { throw "$Name is unavailable. See docs/setup/windows-development.md." }
    return $path
}
function Invoke-Checked([string]$Exe, [string[]]$Arguments) {
    & $Exe @Arguments
    if ($LASTEXITCODE -ne 0) { throw "Command failed (exit $LASTEXITCODE): $([IO.Path]::GetFileName($Exe))" }
}
function Get-Flutter {
    Require-Executable 'flutter.bat' @($(if ($env:FLUTTER_ROOT) { Join-Path $env:FLUTTER_ROOT 'bin/flutter.bat' }), 'C:\flutter\sdk\flutter\bin\flutter.bat')
}
function Get-Dart {
    Require-Executable 'dart.exe' @($(if ($env:FLUTTER_ROOT) { Join-Path $env:FLUTTER_ROOT 'bin/cache/dart-sdk/bin/dart.exe' }), 'C:\flutter\sdk\flutter\bin\cache\dart-sdk\bin\dart.exe')
}
function Get-Supabase {
    Require-Executable 'supabase.exe' @((Join-Path $ProjectRoot '.local/node-tools/node_modules/.bin/supabase.cmd'),(Join-Path $ProjectRoot 'node_modules/.bin/supabase.cmd'))
}
function Assert-LocalConfig {
    $config = Get-Content -Raw (Join-Path $ProjectRoot 'supabase/config.toml')
    if ($config -notmatch '(?m)^project_id\s*=\s*"orient-plus-pharmacy-local"\s*$') { throw 'Unexpected local project identifier. Refusing to continue.' }
    if ($config -notmatch '(?m)^port\s*=\s*54321\s*$' -or $config -notmatch '(?m)^port\s*=\s*54322\s*$') { throw 'Unexpected local ports.' }
    if (Test-Path (Join-Path $ProjectRoot 'supabase/.temp/project-ref')) { throw 'A linked project marker is present. Use an unlinked disposable checkout.' }
    if ($env:DOCKER_HOST -or $env:DOCKER_CONTEXT) { throw 'Explicit Docker host/context override detected. Use a verified local Docker context.' }
}
function Assert-LocalDocker {
    $docker = Require-Executable 'docker.exe'
    $context = & $docker context show 2>$null
    if ($LASTEXITCODE -ne 0 -or -not $context) { throw 'Docker context unavailable.' }
    $endpoint = & $docker context inspect $context --format '{{.Endpoints.docker.Host}}' 2>$null
    if ($LASTEXITCODE -ne 0 -or $endpoint -notmatch '^npipe:/{2,4}\.(/|\\)pipe(/|\\)docker(_engine|DesktopLinuxEngine)$') { throw 'Docker endpoint is not a recognized local Windows named pipe.' }
    $version = & $docker info --format '{{.ServerVersion}}' 2>$null
    if ($LASTEXITCODE -ne 0 -or -not $version) { throw 'Docker daemon unavailable. Start Docker Desktop locally.' }
    Write-Host "Local Docker daemon: $version"
}
function Assert-RunningLocalSupabase([string]$Cli) {
    $raw = & $Cli status --output json 2>$null
    if ($LASTEXITCODE -ne 0) { throw 'Local Supabase status failed.' }
    try { $status = ($raw -join "`n") | ConvertFrom-Json } catch { throw 'Unrecognized CLI status format.' }
    $api = [uri]$status.API_URL
    $db = [uri]$status.DB_URL
    if ($api.Scheme -ne 'http' -or $api.Host -ne '127.0.0.1' -or $api.Port -ne 54321 -or $db.Host -ne '127.0.0.1' -or $db.Port -ne 54322) { throw 'Unexpected database/API target; refusing tests.' }
    Write-Host 'Confirmed loopback API and database ports. Credentials suppressed.'
}
