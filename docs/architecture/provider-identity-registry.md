# Phase 8A - provider identity registry (incremental checkpoint)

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
