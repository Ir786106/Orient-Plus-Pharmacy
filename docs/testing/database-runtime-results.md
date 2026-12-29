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
