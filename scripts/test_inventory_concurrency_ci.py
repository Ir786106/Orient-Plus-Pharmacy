"""Two actual psql sessions against a disposable GitHub-hosted local stack only."""
import argparse
import os
import subprocess
import time
import uuid
from pathlib import Path

parser = argparse.ArgumentParser()
parser.add_argument('--confirm-disposable-ci', action='store_true')
args = parser.parse_args()
root = Path(__file__).resolve().parents[1]
if not args.confirm_disposable_ci or os.environ.get('GITHUB_ACTIONS') != 'true':
    raise SystemExit('Only a confirmed disposable GitHub Actions environment is supported')
if (root / 'supabase/.temp/project-ref').exists() or 'project_id = "orient-plus-pharmacy-local"' not in (root / 'supabase/config.toml').read_text():
    raise SystemExit('Unexpected project or linked configuration')
if os.environ.get('DOCKER_HOST') or os.environ.get('DOCKER_CONTEXT'):
    raise SystemExit('Overridden Docker endpoint rejected')
endpoint = subprocess.check_output(['docker', 'context', 'inspect', '--format', '{{.Endpoints.docker.Host}}'], text=True).strip()
if endpoint != 'unix:///var/run/docker.sock':
    raise SystemExit('Expected local Docker socket')
container = 'supabase_db_orient-plus-pharmacy-local'
if subprocess.check_output(['docker', 'inspect', '--format', '{{.State.Running}}', container], text=True).strip() != 'true':
    raise SystemExit('Expected named database container')
command = ['docker', 'exec', '-i', container, 'psql', '-X', '-U', 'postgres', '-d', 'postgres', '-v', 'ON_ERROR_STOP=1', '-qAt']

def sql(statement):
    result = subprocess.run(command, input=statement, text=True, capture_output=True, timeout=30)
    if result.returncode:
        raise RuntimeError('Local SQL failed: ' + result.stderr[-500:])
    return result.stdout.strip()

def session(statement):
    p = subprocess.Popen(command, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    p.stdin.write(statement)
    p.stdin.close()
    p.stdin = None
    return p

def wait_for(statement, seconds):
    until = time.monotonic() + seconds
    while time.monotonic() < until:
        if sql(statement) == '1':
            return
        time.sleep(.25)
    raise RuntimeError('Expected actual PostgreSQL session overlap was not detected')

org, branch, medicine, batch, actor_a, actor_b, key_a, key_b = [str(uuid.uuid4()) for _ in range(8)]
name_a, name_b = 'orient-a-' + key_a[:8], 'orient-b-' + key_b[:8]
sql(f"""
begin;
insert into auth.users(id,email) values('{actor_a}','{actor_a}@example.invalid'),('{actor_b}','{actor_b}@example.invalid');
insert into public.organizations(id,name) values('{org}','Synthetic CI concurrency');
insert into public.branches(id,organization_id,code,name) values('{branch}','{org}','TEST','Synthetic branch');
insert into public.memberships(organization_id,user_id) values('{org}','{actor_a}'),('{org}','{actor_b}');
insert into public.user_role_assignments(organization_id,user_id,role_code,branch_id) values('{org}','{actor_a}','owner',null),('{org}','{actor_b}','inventory_manager','{branch}');
insert into public.medicines(id,organization_id,sku,name,price_minor,requires_prescription) values('{medicine}','{org}','CONCURRENT','Synthetic unit',100,false);
insert into public.inventory_batches(id,organization_id,branch_id,medicine_id,lot,expiry,quantity) values('{batch}','{org}','{branch}','{medicine}','SYNTHETIC',current_date+90,1);
commit;
""")

def reservation(actor, key):
    return f"begin; set local role authenticated; select set_config('request.jwt.claim.sub','{actor}',true); select public.reserve_stock('{org}','{branch}','{medicine}',1,'{key}');"

workers = []
try:
    a = session(f"set application_name='{name_a}'; {reservation(actor_a,key_a)} select pg_sleep(15); commit;")
    workers.append(a)
    wait_for(f"select count(*) from pg_stat_activity where application_name='{name_a}' and state='active' and wait_event='PgSleep';", 20)
    b = session(f"set application_name='{name_b}'; {reservation(actor_b,key_b)} commit;")
    workers.append(b)
    wait_for(f"select count(*) from pg_stat_activity where application_name='{name_b}' and wait_event_type='Lock';", 10)
    _, a_err = a.communicate(timeout=40)
    _, b_err = b.communicate(timeout=40)
    if a.returncode != 0 or b.returncode == 0 or 'Insufficient eligible stock' not in b_err:
        raise RuntimeError('Expected one winner and one insufficient-stock rollback')
    checks = {
        'balance': (f"select quantity || ':' || reserved from public.inventory_batches where id='{batch}';", '1:1'),
        'single movement': (f"select count(*) from public.stock_movements where organization_id='{org}' and reserved_delta=1;", '1'),
        'single reservation': (f"select count(*) from public.stock_reservations where organization_id='{org}' and status='active';", '1'),
    }
    for name, (statement, expected) in checks.items():
        if sql(statement) != expected:
            raise RuntimeError('Failed invariant: ' + name)
    sql(reservation(actor_a,key_a) + ' commit;')
    if sql(f"select count(*) from public.stock_movements where organization_id='{org}';") != '1':
        raise RuntimeError('Retry duplicated ledger')
    print('PASS: actual lock wait, one winner, rollback, balances and idempotent retry')
finally:
    for worker in workers:
        if worker.poll() is None:
            worker.terminate()
            worker.communicate(timeout=10)
