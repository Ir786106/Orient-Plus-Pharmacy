#requires -Version 7.4
$ErrorActionPreference='Stop'
$script:Root=Split-Path -Parent $PSScriptRoot
$script:Local=Join-Path $script:Root '.local'
. "$PSScriptRoot/setup/common.ps1"
$marker=Join-Path $script:Local 'owned-stack.json'
if(!(Test-Path $marker)){Write-Host 'No stack ownership marker; nothing stopped.';exit 0}
Assert-Target
$script:Docker=Find-Tool 'docker.exe'
if(!(Local-Docker)){throw 'Local Docker context not confirmed.'}
$owner=Get-Content -Raw -LiteralPath $marker|ConvertFrom-Json
if($owner.project -ne 'orient-plus-pharmacy-local' -or $owner.network -ne 'orient-plus-pharmacy-loopback' -or $owner.databaseId -notmatch '^[a-f0-9]{64}$'){throw 'Invalid or incomplete ownership marker; nothing stopped.'}
$id=Invoke-Bounded $script:Docker @('inspect','--format','{{.Id}}','supabase_db_orient-plus-pharmacy-local')
if(!$id.ok -or $id.output.Trim() -ne $owner.databaseId){throw 'Stack identity changed or is unavailable; nothing stopped.'}
$cli=Find-Tool 'supabase.exe' @((Join-Path $script:Local 'node-tools/node_modules/.bin/supabase.cmd'),(Join-Path $script:Root 'node_modules/.bin/supabase.cmd'))
$r=Invoke-Bounded $cli @('stop') 90
if(!$r.ok){throw "Project stack stop failed: $($r.error)"}
Remove-Item -LiteralPath $marker
Write-Host 'Stopped project-owned Supabase stack only; no volumes deleted. Firebase foreground process exits with its foreground command.'

