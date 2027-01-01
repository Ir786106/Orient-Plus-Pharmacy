# Phase 8A — provider identity registry (incremental checkpoint)

Status: additive source implemented; database runtime verification pending. No hosted migration or provider activation.

The eighth migration introduces the private provider_identity registry. Its primary
key is the exact (provider, issuer, subject) tuple; the UUID foreign key refers
to the existing profile and preserves membership, order, ledger and audit IDs.
Opaque Firebase subjects are case-sensitive and never cast to UUID. The native
subject must equal its existing profile UUID. Issuers are explicit allowlisted
strings, with local and hosted native namespaces distinguished. Runtime
verification must additionally isolate deployment environments.

The mapping requires an existing profile, records verification and optional
revocation timestamps, prevents duplicate identities and duplicate mappings
per account/provider/issuer, and rejects invalid values. Table RLS is enabled
without any permissive policies; public, anon, authenticated and service_role
have no table privileges. No exposed RPC, token verifier, backfill, link operation
or account creation has been enabled. No email matching or token storage occurs.

This deliberately inert migration does not remove the profile FK to native auth
users or replace 48 legacy identity references. It is not yet dual authentication.
Future migrations must decouple canonical profile provisioning without fake auth
users, establish a trusted restricted provisioning/consent workflow, validate
issuer/audience/signature/expiry/revocation and migrate all RLS, RPC, storage,
membership, branch, clinical and audit attribution paths. Never accept external
JWTs through legacy authorization. Require actual cross-tenant and linking race
tests before an isolated environment activation.

The new rollback-scoped pgTAP suite declares 16 assertions. It checks grants,
identity separation including UUID-shaped Firebase UIDs, owner mapping uniqueness,
invalid issuers/subjects, foreign keys and revocation constraints. Both CI and
the explicit local runner include it. The prior 84 assertions remain unchanged.

## Local environment diagnostic (2027-01-01 PKT)

- Legacy inbox WSL command present; version option unsupported, status/list
  returned Access is denied in the task environment. Distribution and
  virtualization state therefore remain unknown; no unregister, conversion,
  shutdown or permission modification was attempted.
- Docker client 29.10.2 and Compose 5.8.1 available; user configuration and
  context access denied, engine named pipe absent. Container execution unverified.
- Flutter cache lockfile access was previously denied; direct Dart SDK remains
  usable. Supabase CLI not found on PATH. Firebase CLI is present but hosted
  configuration and authenticated calls are not verified.
- Local Git reports unborn main despite an existing remote; do not overwrite
  the working tree or reinitialize history. Use reviewed remote source comparison
  and the authorized connector if synchronization is available.

Next environment step: ordinary user-owned Windows terminal validation of WSL,
Docker Desktop and CLI; system-level repair only with appropriate authorization.

Local verification: 340/340 Dart smoke/contract/lexical checks passed; core
static analysis reports no issues; static SQL check passed (8 migrations, 42
public tables, 35 controlled definer functions); 19/19 Node packaging/release
fixtures passed. Independent Node check confirmed all four SQL plans total 100.
The Python launcher is inaccessible, so the Python manifest/security scanner
could not execute locally. New database assertions are not runtime-verified.

### Verified CI acceptance at cd45d04e3c3aefee874233c96acb3df20e366647f361619c01a259c3bb9e53dc
- Development verification https://github.com/Ir786106/Orient-Plus-Pharmacy/actions/runs/53122540157 completed success, 7/7 jobs. Eight migrations, 100/100 actual pgTAP assertions, 340 Dart checks, 19 Node fixtures, 11 Flutter widget tests and five web builds. Actual competing reservations, lock wait, one winner, rollback, balances, idempotency and 24 Auth/REST checks passed. Limited scan of 165 source text files passed.
- GitHub PR #1 description updated with final verified results. Main unchanged. No new native artifact or release, existing 0.7.0+70 demo preserved.
- Registry checkpoint accepted at isolated CI level only. Dual authentication still disabled: next decouple canonical provisioning and implement verified resolver plus exhaustive RLS/RPC/storage migration and adversarial linking tests. Local WSL/Docker environment remains blocked, no hosted changes.

## Phase 8B.1 - canonical native lineage checkpoint (2027-01-01)
- Ninth additive migration preserves existing profile UUIDs and native deletion protection by backfilling restricted native bindings before dropping the direct profile FK to auth users. Native signup atomically creates the profile and lineage; a collision rejects rather than links. Independent canonical profiles no longer require fabricated auth users.
- Added owner-only private post-verification lookup: exact provider/issuer/subject comparison, native lineage and ban check, mapping revocation and deployment-issuer match. This is not a JWT verifier or a connected session resolver; no external provisioning/linking, account-wide disable or policy/RPC/storage migration is enabled. Existing 48 direct native authorization references remain a hard gate.
- Added 22 rollback-scoped pgTAP assertions (122 total planned), explicit CI and local test manifests, and updated immutable migration inventory (343 domain checks including 30 lexical checks). Local 343/343 Dart checks, core analyzer clean, 19/19 Node fixtures, static SQL structure passed (9 migrations, 42 public tables, 37 controlled definer declarations). Runtime SQL acceptance pending isolated CI.
- Latest review build at 45a35a73dbc2a5c0cd8126e79794e633ead5cdc3bbf10688b269a7b742ec5d63 remains verified: native and verification CI passed; no new app source binary, version or release. Windows Git transport still fails Schannel SEC_E_NO_CREDENTIALS; GitHub CLI reports invalid token. Connector retrieved CI archive references but local transfer failed; no verified local package installed. No hosted database/provider changes.

- Final prior isolated CI: 53126891887, all seven verification jobs passed (122 database assertions). External authentication is still not enabled; full policy/RPC/storage migration and verified gateway are mandatory before activation.
