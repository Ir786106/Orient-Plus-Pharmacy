# Orient Plus Pharmacy - project status
Updated: 2026-12-29

## Current milestone
0.6.1 - partial Phase 6B. 236/236 local domain checks passed; Git checkout, Flutter and database runtime remain blocked. See Phase 6B evidence below.

## Implemented
- Existing 0.3.0 catalog, inventory, FEFO, POS/refunds, procurement, CRM and partial finance preserved; default BR-MAIN records keep IDs/history.
- AccessPolicy: 13 immutable roles, deny-by-default branch scope, role assignment restrictions and qualified pharmacist clinical gate.
- Workforce/branches: employee IDs, add/edit/deactivate, synthetic contacts, branch assignment, job/department text, manager checks, branch codes and two default branches. Branch closure prohibited pending reconciliation.
- Shared inventory ledger: branch provenance, reservations/free quantity, optional PO unit cost, default branch isolation and branch stock view. One-batch transfer lifecycle, separate approver, dispatch, in-transit, partial/full receipt, discrepancy notes, idempotency, immutable stock movements. Destination cannot receive unapproved or blocked/expired stock.
- Attendance: shifts, overlaps, overnight times, check-in/out and worked duration, leave approval/rejection.
- Notifications: generic branch/role targeting, duplicate prevention, mark/read/mute, per-user preferences; generated from audited UI domain events. FCM interface only.
- Settings: validated organization preferences, invoice/threshold placeholders, appearance and integration status. No safety override. Audit structured attributes and immutable read snapshots. Legacy catalog, inventory, POS and procurement controller audit hooks and coarse action permissions.
- Eight source routes/screens and dashboard KPIs; protected review route hidden for demo administrators. Two clearly synthetic personas enable separate transfer approval, not real authentication.
- New: packages/core/lib/{access_control,audit,workforce,stock_transfers,attendance,system_admin}.dart; apps/admin_app/lib/administration_{state,pages}.dart; scripts/smoke_phase4.dart; docs/architecture/phase4-administration.md; docs/testing/phase4-milestone.md.
- Modified: operations.dart, procurement.dart, admin main.dart/operations_pages.dart/operations_state.dart/procurement_state.dart, app_test.dart, tracking docs and traceability.

## Verification
- Baseline before dependency changes: 94/94 domain checks rerun.
- Final: 7 core + 28 operations + 34 procurement + 25 business + 67 Phase 4 = 161/161 passed; core analyzer no issues; Dart source formatted. Flutter lint package unresolved.
- Flutter metadata 3.47.2, Dart 3.13.2; SDK lockfile read/write-open denied and doctor failed before compilation. No competing visible process. No alternate project SDK found. Flutter pub get/analyze/test/build remain blocked. Widget tests/visual layouts not executed.
- Git files still untracked/no commits (existing repo/history preserved); no push or production connection. Supabase/Firebase/Docker blockers remain from earlier milestone. No secrets, real employee/customer records, actual payments or dispensing.

## Pending / partial
- Rich employee forms, separate department/designation entities, document/emergency metadata UI, advanced filters/pagination, branch closure/reconciliation, branch expenses/comparison, employee identity and credential linking.
- One-batch transfer only; multi-line transfers, reconciliation or return of disputed stock, organization-wide lot recall propagation and real transactional reservation/concurrency remain pending. Legacy POS/receiving/purchasing and CRM remain main-branch only.
- Fixed role matrix; role CRUD/custom grants, authenticated user/branch assignment, granular per-action legacy permissions, server RLS, no production security claim.
- Attendance correction/late/monthly reports and payroll pending; no invasive tracking. Notification priority, related links, inventory alert automation, FCM delivery and persistent preferences pending.
- Settings stored in memory; language, invoice/threshold settings not wired across legacy modules; appearance works by source, not verified. Audit date/filter/export, failed events, server event attribution and tamper-resistant storage pending.
- Online orders, customer checkout, pharmacist/rider app, database schemas and AI service/OrientRx-LM training remain incomplete; source requirements text previously reviewed, figure/per-ID NFR review pending.

## Next milestone
1. Provision approved writable Flutter/cache and package access, compile/analyze/test/build/visual QA at requested widths.
2. Finish partial Phase 4 workflows; backend schema/RLS, transactional inventory and authenticated role claims. Then customer/pharmacist/rider workflows and isolated OCR/OrientRx-LM.
## GitHub publication attempt (2026-12-29)
- User authorized a normal GitHub push to the existing origin. Replaced README.md with the 0.4.0 development overview, setup instructions, verified domain checks and explicit limitations.
- Reviewed the untracked file list and common credential signatures; no matching secret signatures were detected. This is a limited scan, not a comprehensive security audit.
- git ls-remote --symref origin HEAD failed (exit 128: getaddrinfo() thread failed to start); remote history was not verified.
- git add failed: Unable to create .git/index.lock: Permission denied. No commit or push occurred. Git metadata was not modified outside the authorized sandbox. Resume after normal Git write/network access is restored; inspect remote history first, never force-push.

## GitHub publication completed (2026-12-29)
- Authorized GitHub connector confirmed repository write permissions and an empty main branch. Created the README initial commit and published all 55 Git-trackable project files on main with a normal non-force ref update.
- Source publication commit: 4b0831d2a3e37cc316d29ac0a26b5f8243fc6fd4f7a25456b56399c792d751d0
- Verified remote commit file list and byte-for-byte readback of README, admin main, stock transfer core, Phase 4 smoke script and project status.
- Local Git CLI index and network restrictions remain; the local working tree has not been staged or synchronized with the remote commit. No live database or production deployment was performed.

## Phase 5 — 0.5.0 development foundation (partial acceptance)
- Preserved existing 0.4.0 domain and frontend sources. Baseline 161/161 rerun; added 20 backend contract checks (181 total), all passed. Static core analysis clean. See docs/testing/phase5-milestone.md.
- Added six migration source files (42 public tables with RLS declarations, 33 controlled security-definer declarations; static structure check only). Identity/role scope, inventory reservations/adjustments, multi-line transfer state/receipt/loss, customer order/Rx hold/cancellation, private clinical metadata and notification/settings, basic procurement/PO receipt and non-Rx POS/refund records. All use synthetic local development plan; database execution and runtime security not verified.
- Added supabase/config.toml, seed.sql, local tests/phase5/phase5.test.sql (41 assertions, NOT executed), core backend.dart, orient_data_access package with Supabase gateway and separate connected_main.dart entry points for both apps, three .env.example templates, smoke_backend.dart and check_backend_sql.dart. Added nine architecture/security/testing docs and updated tracking/traceability.
- New connected UI source has explicit mode/config, sign-in and reset request, restored-session state, sign-out, staff role scope or retail listings, error/empty/retry. Not connected or compiled; existing mock main.dart remains default. No fallback. Actual Supabase Auth, MFA, assignment lifecycle, local owner bootstrap, full registration/reset callback, business UI integration pending.
- Current environment: Flutter cache lockfile read/write-open denied, no visible conflicting process; Dart 3.13.2 works. Docker CLI 29.10.2 but daemon API pipe absent and config denied; Supabase CLI and psql absent. No local migrations run, no live remote database or Firebase connection. No GitHub push for Phase 5; previous 0.4.0 publication remains intact.
- Pending: execute SQL and negative RLS/concurrent tests on clean local stack; dependency solve and Flutter tests/build/visual QA; typed DTO/repository integration across existing workflows; custom roles, attendance corrections, rich workforce, payments, full catalog and supplier return/accounting normalization, notifications delivery, actual secure file upload and qualified clinical verification, AI worker/model implementation. No prescription fulfillment enabled.
- Next: provision authorized writable SDK/cache and working local Docker/Supabase CLI, run local migration/pgTAP/lint and API tests, fix runtime failures before connected app integration. No hosted changes until separate authorization and compliance/security approval.

## Phase 5B - 0.5.1 partial acceptance (2026-12-29)
- Re-executed all six domain suites (181/181 passed). Reproducible runner exit 0 after using supported per-command `--suppress-analytics` for Dart analysis; no code issues. Formatter checked 38 Dart files, no modifications, exit 0; unresolved Flutter lint package warning.
- New 00700 security/integrity migration preserves the original six and strengthens order/prescription customer lineage, transfer event/item, receipt/item and sale allocation branch relationships; active branch checks and restrictive private Storage policies. Static structure pass: seven migrations, 42 declared RLS tables, 35 definer declarations (32 distinct functions). No DB syntax/runtime verification.
- Added `supabase/tests/phase5b/{security,procurement}.test.sql` (28 + 15 new assertions); 84 total prepared, zero executed. Added local two-connection concurrency script; requires actual lock overlap, one last-unit winner, rollback and idempotency; unexecuted.
- Added 10 PowerShell scripts: dev_common, check_environment, start_local_backend, verify_database, run_regression_tests, run_flutter_checks, start_connected, start_connected_admin, start_connected_customer, test_inventory_concurrency. Parser checks passed; diagnostic and local startup failed closed; regression runner passed. Added `.github/workflows/local-verification.yml` local-only PR/manual CI source (not executed/pushed).
- Environment: Dart 3.13.2 and Node 26.5.0 present. Flutter cache read/write open access denied, zero-byte lockfile, no visible competing process; version command stalled and was stopped. No alternate writable SDK found. Current PATH exposes neither Docker, Firebase, Supabase CLI nor psql; Docker app data exists but executable not found at standard path and daemon pipes absent. Registry request to npm failed EACCES. No system permission changes, remote DB or deployment.
- Added setup docs (Windows, Flutter cache, local Supabase), source table/definer security audit, database runtime/connected verification and Phase 5B acceptance report. Existing mock/connected Flutter sources preserved; actual auth, UI, all migrations/RLS and concurrent tests, connected persistence, clinical storage upload and payment workflows remain blocked/unverified.
- Next: authorized writable SDK and ordinary Docker Desktop session + compatible local Supabase CLI; run clean local migration, pgTAP, lint, actual auth and separate-connection tests; fix actual failures before integrating connected operations. No GitHub push or hosted migration without fresh approval.

## Phase 6 - 0.6.0 partial (2026-12-29)
- GitHub verified default main 0.4.0 and local 0.5.1. Compared all 55 remote files; 44 identical, 11 revised, 49 new, no deletion. Fresh user confirmation obtained after initial publication rejection. Published 104-file 0.5.1 snapshot on development/phase-6 as d00857bb4804c45a6b546e831bcb490f902dd6f83a43612f2aa3ba9ed8457ae5; remote migration byte readback matched. Main unchanged. Local Git no commits and getaddrinfo failure persists; connector commit, not local staging/push. Continuous sync policy documented.
- Re-executed 181 previous + 31 new typed-read checks = 212/212. Core analysis clean. Static SQL check: 7 migrations, 42 declared RLS tables, 35 definer declarations. No migration execution, 84 existing DB assertions unexecuted. Flutter lockfile still denied; Docker/Supabase/Firebase/psql not on PATH; Python executable alias inaccessible.
- New packages/core/lib/connected_read.dart and scripts/smoke_connected_read.dart strict retail/inventory/customer-order records and explicit scoped filters. Connected UI source supports customer order history and scoped inventory read for branch roles. No checkout/mutations or clinical action enabled; Flutter compile/launch unverified.
- Expanded .github/workflows/local-verification.yml into separate Dart, Flutter, database, transactional and security jobs. Added Python CI actual-connection reservation, real Auth/REST customer-order and limited public-source scan scripts. Scripts unexecuted locally; CI conclusions pending. No hosted changes/deployment. See docs/testing/phase6-milestone.md and docs/testing/end-to-end-results.md.
- Next: inspect CI run and genuine failures; verify actual clean migrations, RLS and distinct identity REST, concurrency, Flutter before enabling connected transactions. Full supplier/payment/checkout, pharmacist, rider, Firebase and OrientRx-LM pending.
- Remote Phase 6 source checkpoint verified on development/phase-6: 9ea72b478fe09b2f60ff6c341f6c45853cb54221db7d54f3e28d69f1eca27598. All 22 expected changed paths returned; eight source/config/status samples matched bytes. Draft PR #1 https://github.com/Ir786106/Orient-Plus-Pharmacy/pull/1 (unmerged, main unchanged).
- Actual CI run https://github.com/Ir786106/Orient-Plus-Pharmacy/actions/runs/52581861990: five jobs failed at actions/checkout@v4 (Dart, Flutter admin, Flutter customer, database, security); transactional skipped because database dependency failed. Logs show `fatal: couldn't find remote ref 9ea72b478fe09b2f60ff6c341f6c45853cb54221db7d54f3e28d69f1eca27598`, exit 128, after repeated checkout attempts. No SDK install, tests or migrations executed on CI. Connector readback succeeded, runner Git transport did not. No safe fix proven; restore normal Git clone/fetch or reconcile commit visibility before retry. No test disabled or branch protection bypassed.

## Phase 6B - 0.6.1 partial (2026-12-29)
- Baseline 212/212 rerun, new checkout draft 24/24, total 236/236; core Dart analysis clean. Formatter exit 0, 42 files unchanged; unresolved flutter_lints warnings. PowerShell regression file execution denied by system policy; equivalent individual Dart commands ran without changing policy.
- New files: packages/core/lib/checkout_draft.dart, scripts/smoke_checkout_draft.dart, scripts/verify_database_manifest.py, docs/development/git-checkout-recovery.md, docs/architecture/checkout-integration.md, docs/testing/phase6b-milestone.md. Modified CI workflow, scripts/verify_database.ps1 and tracking documents. No SQL migration changed.
- Local git HEAD unborn and ls-remote getaddrinfo error. Connector checkpoint 82d0073c6113b189fe8503cdd96cee25a3fede5cedd5ea914e6524d817796b76 readable, but run 52582369131 failed same ref fetch as earlier 52581861990; transactional skipped each time. Added exact SHA guard, checkout recovery unproven.
- Docker executable now discovered (29.10.2); default npipe daemon unavailable, config read denied. Firebase cmd discovered, not connected. Supabase/psql absent. Flutter lock write-open denied, version stalled then cancelled; SDK remains blocked. No security settings changed.
- Static SQL 7 migrations, 42 declared RLS tables, 35 definer declarations; 84 planned across 3 files, 0 executed. Prepared explicit paths and manifest guard; Python locally unavailable. Auth, RLS, concurrency, Flutter builds, real checkout and administrative mutations all unverified. No clinical/rider, production, hosted database or deployment.
- Next restore ordinary Git transport and writable Flutter SDK plus disposable local Docker/Supabase. Run all gates, then connect tested checkout and admin operations.
