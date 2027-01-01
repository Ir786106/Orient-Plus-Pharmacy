"""Real GoTrue + PostgREST integration test, isolated CI stack only; no hosted keys."""
import argparse
import json
import os
import secrets
import subprocess
import urllib.error
import urllib.request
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
status = json.loads(subprocess.check_output(['supabase', 'status', '-o', 'json'], cwd=root, stderr=subprocess.DEVNULL, text=True))
base = 'http://127.0.0.1:54321'
if status.get('API_URL') != base:
    raise SystemExit('Expected loopback API')
# Local public API key only; never read or use a service role key.
key = status.get('PUBLISHABLE_KEY') or status.get('ANON_KEY')
if not key:
    raise SystemExit('Local public API key unavailable')

class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *args, **kwargs):
        return None

opener = urllib.request.build_opener(urllib.request.ProxyHandler({}), NoRedirect())
checks = 0

def request(path, method='GET', token=None, payload=None):
    headers = {'apikey': key, 'Content-Type': 'application/json', 'Prefer': 'return=representation'}
    if token:
        headers['Authorization'] = 'Bearer ' + token
    data = json.dumps(payload).encode() if payload is not None else None
    req = urllib.request.Request(base + path, data=data, headers=headers, method=method)
    try:
        with opener.open(req, timeout=15) as response:
            raw = response.read()
            return response.status, json.loads(raw) if raw else None
    except urllib.error.HTTPError as exc:
        # Never log response bodies, returned JWTs or account passwords.
        return exc.code, None

def check(condition, label):
    global checks
    if not condition:
        raise RuntimeError('Failed: ' + label)
    checks += 1

def customer():
    email = 'ci-' + uuid.uuid4().hex + '@example.com'
    password = secrets.token_urlsafe(30)
    code, signup = request('/auth/v1/signup', 'POST', payload={'email': email, 'password': password})
    check(code in (200, 201) and isinstance(signup, dict), 'customer signup')
    code, session = request('/auth/v1/token?grant_type=password', 'POST', payload={'email': email, 'password': password})
    check(code == 200 and isinstance(session, dict) and bool(session.get('access_token')), 'actual password login')
    return session['user']['id'], session['access_token']

user_a, token_a = customer()
user_b, token_b = customer()
check(user_a != user_b, 'distinct actual identities')
for user, token in [(user_a, token_a), (user_b, token_b)]:
    code, rows = request('/rest/v1/profiles?select=id', token=token)
    check(code == 200 and rows == [{'id': user}], 'own profile and cross-user isolation')
    code, rows = request('/rest/v1/user_role_assignments?select=id', token=token)
    check(code == 200 and rows == [], 'signup has no staff roles')
    code, rows = request('/rest/v1/inventory_batches?select=id', token=token)
    check(code == 200 and rows == [], 'customer cannot read inventory')
code, rows = request('/rest/v1/medicines?select=id&retail_enabled=eq.true', token=token_a)
check(code == 200 and len(rows) >= 2, 'authorized retail catalog')
address = str(uuid.uuid4())
code, _ = request('/rest/v1/customer_addresses', 'POST', token_a, {'id': address, 'user_id': user_a, 'address': 'Synthetic CI address'})
check(code == 201, 'customer-owned address created')
code, rows = request('/rest/v1/customer_addresses?select=id&id=eq.' + address, token=token_b)
check(code == 200 and rows == [], 'other customer cannot view address')
org = '10000000-0000-4000-8000-000000000001'
branch = '20000000-0000-4000-8000-000000000001'
otc = '30000000-0000-4000-8000-000000000001'
rx = '30000000-0000-4000-8000-000000000002'
params = {'p_org': org, 'p_branch': branch, 'p_address': address, 'p_items': [{'medicine_id': otc, 'quantity': 1}], 'p_key': str(uuid.uuid4())}
code, order = request('/rest/v1/rpc/create_order', 'POST', token_a, params)
check(code == 200 and isinstance(order, str), 'create actual OTC order')
code, duplicate = request('/rest/v1/rpc/create_order', 'POST', token_a, params)
check(code == 200 and duplicate == order, 'idempotent order retry')
code, rows = request('/rest/v1/orders?select=id,status,total_minor&id=eq.' + order, token=token_a)
check(code == 200 and rows == [{'id': order, 'status': 'confirmed', 'total_minor': 15000}], 'server price and OTC status')
code, rows = request('/rest/v1/orders?select=id&id=eq.' + order, token=token_b)
check(code == 200 and rows == [], 'cross-customer order read rejected')
cancel = {'p_org': org, 'p_order': order, 'p_key': str(uuid.uuid4())}
code, _ = request('/rest/v1/rpc/cancel_order', 'POST', token_b, cancel)
check(code >= 400, 'cross-customer cancellation denied')
code, _ = request('/rest/v1/rpc/cancel_order', 'POST', token_a, cancel)
check(code == 200, 'own order cancellation')
code, rows = request('/rest/v1/orders?select=status&id=eq.' + order, token=token_a)
check(code == 200 and rows == [{'status': 'cancelled'}], 'persisted cancelled state')
params['p_items'] = [{'medicine_id': rx, 'quantity': 1}]
params['p_key'] = str(uuid.uuid4())
code, rx_order = request('/rest/v1/rpc/create_order', 'POST', token_a, params)
check(code == 200 and isinstance(rx_order, str), 'Rx order held')
code, rows = request('/rest/v1/orders?select=status,requires_prescription&id=eq.' + rx_order, token=token_a)
check(code == 200 and rows == [{'status': 'pending_verification', 'requires_prescription': True}], 'Rx cannot confirm automatically')
code, _ = request('/rest/v1/orders?id=eq.' + rx_order, 'PATCH', token_a, {'status': 'confirmed'})
check(code >= 400, 'direct clinical bypass denied')
print(f'PASS: {checks} real Auth and REST checks')
