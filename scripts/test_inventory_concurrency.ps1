param([switch]$ConfirmDisposableLocal)
. "$PSScriptRoot/dev_common.ps1"
if (-not $ConfirmDisposableLocal) { throw 'Disposable local environment confirmation required. This suite commits unique synthetic fixtures.' }
Push-Location $ProjectRoot
$jobs = @()
try {
    Assert-LocalConfig; Assert-LocalDocker
    $cli = Get-Supabase; Assert-RunningLocalSupabase $cli
    $docker = Require-Executable 'docker.exe'
    $container = 'supabase_db_orient-plus-pharmacy-local'
    $running = & $docker inspect --format '{{.State.Running}}' $container 2>$null
    if ($LASTEXITCODE -ne 0 -or $running -ne 'true') { throw 'Expected local database container not running.' }
    function Sql([string]$statement) {
        $result = $statement | & $docker exec -i $container psql -X -U postgres -d postgres -v ON_ERROR_STOP=1 -qAt
        if ($LASTEXITCODE -ne 0) { throw 'Local SQL command failed.' }
        return ($result -join "`n").Trim()
    }
    $org = [guid]::NewGuid().ToString(); $branch = [guid]::NewGuid().ToString(); $medicine = [guid]::NewGuid().ToString(); $batch = [guid]::NewGuid().ToString()
    $actorA = [guid]::NewGuid().ToString(); $actorB = [guid]::NewGuid().ToString(); $keyA = [guid]::NewGuid().ToString(); $keyB = [guid]::NewGuid().ToString()
    $nameA = "orient-a-$($keyA.Substring(0,8))"; $nameB = "orient-b-$($keyB.Substring(0,8))"
    $null = Sql @"
begin;
insert into auth.users(id,email) values('$actorA','$actorA@example.invalid'),('$actorB','$actorB@example.invalid');
insert into public.organizations(id,name) values('$org','Synthetic concurrency fixture');
insert into public.branches(id,organization_id,code,name) values('$branch','$org','TEST','Synthetic branch');
insert into public.memberships(organization_id,user_id) values('$org','$actorA'),('$org','$actorB');
insert into public.user_role_assignments(organization_id,user_id,role_code,branch_id) values('$org','$actorA','owner',null),('$org','$actorB','inventory_manager','$branch');
insert into public.medicines(id,organization_id,sku,name,price_minor,requires_prescription) values('$medicine','$org','CONCURRENT','Synthetic unit',100,false);
insert into public.inventory_batches(id,organization_id,branch_id,medicine_id,lot,expiry,quantity) values('$batch','$org','$branch','$medicine','SYNTHETIC',current_date+90,1);
commit;
"@
    $firstSql = "set application_name='$nameA'; begin; set local role authenticated; select set_config('request.jwt.claim.sub','$actorA',true); select public.reserve_stock('$org','$branch','$medicine',1,'$keyA'); select pg_sleep(15); commit;"
    $secondSql = "set application_name='$nameB'; begin; set local role authenticated; select set_config('request.jwt.claim.sub','$actorB',true); select public.reserve_stock('$org','$branch','$medicine',1,'$keyB'); commit;"
    $worker = { param($exe,$container,$sql); $output = $sql | & $exe exec -i $container psql -X -U postgres -d postgres -v ON_ERROR_STOP=1 -qAt 2>&1; [pscustomobject]@{ExitCode=$LASTEXITCODE; Output=($output -join "`n")} }
    $jobs += Start-Job -ScriptBlock $worker -ArgumentList $docker,$container,$firstSql
    $deadline = (Get-Date).AddSeconds(20); $holding = $false
    while ((Get-Date) -lt $deadline) {
        if ((Sql "select count(*) from pg_stat_activity where application_name='$nameA' and state='active' and wait_event='PgSleep';") -eq '1') { $holding = $true; break }
        Start-Sleep -Milliseconds 250
    }
    if (-not $holding) { throw 'Could not demonstrate first connection holding reservation.' }
    $jobs += Start-Job -ScriptBlock $worker -ArgumentList $docker,$container,$secondSql
    $deadline = (Get-Date).AddSeconds(12); $overlap = $false
    while ((Get-Date) -lt $deadline) {
        if ((Sql "select count(*) from pg_stat_activity where application_name='$nameB' and wait_event_type='Lock';") -eq '1') { $overlap = $true; break }
        Start-Sleep -Milliseconds 250
    }
    $null = Wait-Job -Job $jobs -Timeout 40
    if (@($jobs | Where-Object State -ne 'Completed').Count -ne 0) { throw 'Concurrency worker timeout or failure.' }
    $a = Receive-Job $jobs[0]; $b = Receive-Job $jobs[1]
    if (-not $overlap -or $a.ExitCode -ne 0 -or $b.ExitCode -eq 0 -or $b.Output -notmatch 'Insufficient eligible stock') { throw 'Concurrency invariant failed or overlap not proven.' }
    $result = Sql "select quantity || ':' || reserved from public.inventory_batches where id='$batch';"
    if ($result -ne '1:1') { throw 'Last-unit reservation failed balance check.' }
    if ((Sql "select count(*) from public.stock_movements where organization_id='$org' and reserved_delta=1;") -ne '1') { throw 'Expected exactly one movement.' }
    if ((Sql "select count(*) from public.stock_reservations where organization_id='$org' and status='active';") -ne '1') { throw 'Failed request did not roll back.' }
    $null = Sql "begin; set local role authenticated; select set_config('request.jwt.claim.sub','$actorA',true); select public.reserve_stock('$org','$branch','$medicine',1,'$keyA'); commit;"
    if ((Sql "select count(*) from public.stock_movements where organization_id='$org';") -ne '1') { throw 'Retry duplicated stock ledger.' }
    Write-Host 'PASS: concurrent last-unit reservation, actual lock overlap, one winning transaction, rollback and idempotent retry.'
    Write-Host 'Unique synthetic fixtures retained in disposable local database; no existing records deleted.'
} finally {
    foreach ($job in $jobs) { if ($job.State -eq 'Running') { Stop-Job $job }; Remove-Job $job }
    Pop-Location
}
