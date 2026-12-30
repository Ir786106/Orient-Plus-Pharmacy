# Database runtime results - Phase 5B

Date: 2026-12-29. **Blocked before local startup**. `scripts/start_local_backend.ps1 -ConfirmDisposableLocal` exited 1 because docker.exe not available; expected engine named pipes absent. Node v26.5.0 present, `npm view supabase version` denied with EACCES. CLI and psql not found on PATH. No container, database, migration, seed, user account, RLS or concurrency execution.

| Suite | Prepared | Executed | Passed | Failed | Blocked |
|---|---:|---:|---:|---:|---:|
| Phase 5 pgTAP | 41 | 0 | 0 | 0 | 41 |
| Phase 5B security pgTAP | 28 | 0 | 0 | 0 | 28 |
| Phase 5B procurement pgTAP | 15 | 0 | 0 | 0 | 15 |
| Total | 84 | 0 | 0 | 0 | 84 |

One separate real-connection inventory concurrency script prepared, not executed. All seven migration sources present, 42 public table definitions and RLS declarations, 35 controlled definer declarations; actual database table count unknown. No hosted changes. Source-level review and test preparation are not database runtime evidence.

## Phase 6B
Docker CLI 29.10.2 visible, but daemon pipe missing and local configuration access denied. Supabase and psql absent. No database execution. All seven migration files preserved; three nested test plans independently inspected (84 assertions). Explicit suite paths prepared for CI and PowerShell; none run. Actual migration, RLS, Auth and concurrency counts remain zero.

## First successful disposable CI database execution (2026-12-30)
Commit 0ec71f5d2771023df4acce3d3ea979e67e49e3c541dcd3c1a8e220e8c55a2b4f, CI run 52748478079, database job 163259145871: exact SHA256 checkout passed; local Supabase CLI installed, unlinked local config verified, all seven migrations observed applying in order. Schema lint: No schema errors found. pgTAP output: Tests=41 Result PASS; Tests=28 Result PASS; Tests=15 Result PASS. Total executed and passed: 84/84. Distinct authenticated and actual overlapping transaction integration test job is separate and still pending at this observation. No hosted data, credentials or production deployment. These results verify the tested source revision, not the blocked local Windows environment.

## Verified CI runtime and artifacts (2026-12-30)
Tested revision 0ec71f5d2771023df4acce3d3ea979e67e49e3c541dcd3c1a8e220e8c55a2b4f. Verification run 52748478079: 7 migrations, 84/84 pgTAP, schema lint, Dart and security jobs passed; transactional job 163260249606 logs PASS actual lock wait, one winner, rollback, balances and idempotent retry; PASS 24 real Auth and REST checks. Native run 52748478128: Customer Android APK 156521612 bytes, debug APK signature scheme v2 verified; uploaded artifact ID 18239422881 archive 75570278 bytes. Customer Windows portable ZIP 11731789 bytes, real runner EXE/runtime/package validated; uploaded artifact ID 18239764312 archive 11720972 bytes. No launch/install verified; no production signing. These are verified remote artifacts, not local dist files. Native aggregate skipped because both admin jobs failed informational analyzer exit. Latest source checkpoint d90965d38e2750ee063953f660ce29f6cda8a91fc8409f3a65bc823fccc45f34 (12 reviewed corrective paths, four byte-matched), runs 52749277016 and 52749276918 in progress. PR #1 updated with actual evidence, draft/unmerged; main and hosted Supabase unchanged. Local user workspace retains runtime blockers. Do not claim latest revision already built.
