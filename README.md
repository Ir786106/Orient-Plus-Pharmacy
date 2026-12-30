# Orient Plus Pharmacy

**AI-Powered Pharmacy Management & Online Medicine Delivery System**

A modular pharmacy operations and online delivery platform designed for Pakistan, using PKR, Flutter and a planned Supabase/PostgreSQL backend. OrientRx-LM is a separate planned research model for evidence-linked prescription extraction, not an autonomous prescribing system.

## Development status

| Milestone | Status |
|---|---|
| Current development version | 0.6.2 - partial Phase 6C |
| Domain smoke checks | 241/241 passed on 2026-12-30 |
| Core Dart static analysis | Passed |
| Flutter analysis, widget tests and builds | Blocked by SDK cache permissions |
| Backend / Firebase / OrientRx-LM | SQL and adapter source prepared; not connected or trained |

This repository contains a **synthetic, in-memory development prototype**. It is not ready for real dispensing, online payments, authentication, clinical use or production deployment. All demonstration records reset when the application restarts.

## Features

| Workspace | Current implementation |
|---|---|
| Admin | Dashboard, medicine catalogue, batch inventory, expiry, FEFO, POS and refunds |
| Procurement | Suppliers, purchase orders, approval, partial goods receiving, purchase returns and supplier balances |
| CRM and finance | Synthetic customer profiles, POS history, feedback, illustrative loyalty and partial ledger reporting |
| Workforce | Employees, branch assignments, shifts, attendance and leave |
| Branch operations | Branch-aware stock, reservations, single-batch transfers, approval, dispatch, partial receipt and discrepancy reporting |
| Administration | Fixed 13-role demo access policy, notifications, settings and append-only audit records |
| Customer | Landing page, catalogue, demo cart and account/prescription placeholders |
| Pharmacist / rider | Planned separate role applications |
| AI | Planned OCR, evidence-linked drafts and custom OrientRx-LM research |

## Technology stack

- **Frontend:** Flutter, Dart, Material Design 3, Riverpod and GoRouter.
- **Backend (planned):** Supabase Auth, PostgreSQL, Storage, Realtime and Edge Functions. Supabase Auth is the sole planned identity provider.
- **Notifications (planned):** Firebase Cloud Messaging, supported Crashlytics and privacy-approved analytics.
- **AI research (planned):** Python, FastAPI, OpenCV, PyTorch, custom tokenizer, scratch Transformer model and optional PEFT/LoRA comparison.
- **Development:** Git, Docker and automated domain tests.

## Repository structure

```text
apps/
  admin_app/           Admin Flutter source and widget test sources
  customer_app/        Customer Flutter foundation
packages/
  core/                Shared domain models and repositories
  design_system/       Shared Flutter theme and components
docs/
  architecture/        Architecture and integration plans
  requirements/        Requirement traceability
  testing/             Executed test reports and blockers
supabase/              Local-only SQL migrations and tests
scripts/               Standalone domain smoke checks
.env.example           Public configuration placeholders only
PROJECT_STATUS.md      Current milestone and limitations
DEVELOPMENT_ROADMAP.md  Phased development plan
CHANGELOG.md           Development history
```

Pharmacist/rider and AI application implementations remain planned. Supabase contains unexecuted migration/test sources; Git does not track empty directories.

## Local development

Prerequisites: a working Flutter SDK with compatible Dart (project requires Dart >= 3.7 and < 4.0), Git, and a supported browser or target platform. Docker and the Supabase/Firebase tooling are needed only when backend integration is implemented.

From the repository root:

```powershell
flutter doctor
cd apps/admin_app
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
```

For the customer application, run the same Flutter commands from `apps/customer_app`. Native platform scaffolding and service configuration remain pending.

**Known environment blocker:** The current development environment denies write access to `C:\flutter\sdk\flutter\bin\cache\lockfile`. Flutter doctor, pub get, analyze, test and web build were attempted and failed at lock acquisition. Use an authorized writable Flutter SDK/cache and package-access environment; do not disable security safeguards or delete an active lockfile.

## Run domain validation

The standalone Dart checks do not require Flutter dependency resolution. From the repository root:

```powershell
dart run scripts/smoke_core.dart
dart run scripts/smoke_operations.dart
dart run scripts/smoke_procurement.dart
dart run scripts/smoke_business.dart
dart run scripts/smoke_phase4.dart
dart analyze packages/core/lib
```

| Suite | Last executed result |
|---|---:|
| Core | 7/7 |
| Inventory and POS | 28/28 |
| Procurement | 34/34 |
| CRM and financial calculations | 25/25 |
| Workforce and administration | 67/67 |
| Backend contracts | 20/20 |
| Typed connected reads | 31/31 |
| **Total** | **212/212** |

These are domain checks, not Flutter UI tests or production integration tests. See the [Phase 4 verification report](docs/testing/phase4-milestone.md).

## Demonstration workflow

The main branch retains existing medicine, inventory, POS and purchasing records. A second synthetic branch starts empty. In the Roles screen, the separate fictional owner/approver personas support transfer approval demonstrations. This role switch is not authentication.

## Security and pharmacy safety

- Never commit credentials, service-account files, private keys, real customer records or patient data.
- Use environment variables and `.env.example` placeholders; do not put the Supabase service-role key in Flutter.
- PostgreSQL transactions and server-enforced branch/role authorization are mandatory before live operations.
- AI output must remain an evidence-linked, unverified draft; only a qualified, authorized pharmacist may verify prescriptions.
- No automatic prescribing, dosage inference, substitutions, dispensing or prescription approval.
- Production release requires security, privacy and applicable Pakistan pharmacy compliance review by qualified personnel.

## Documentation

- [Project status](PROJECT_STATUS.md)
- [Development roadmap](DEVELOPMENT_ROADMAP.md)
- [Changelog](CHANGELOG.md)
- [Requirement traceability](docs/requirements/traceability.md)
- [Architecture decisions](docs/architecture/decisions.md)
- [Workforce and multi-branch architecture](docs/architecture/phase4-administration.md)
- [Procurement and CRM architecture](docs/architecture/procurement.md)

## Next milestone

Resolve Flutter environment blockers, complete UI verification and remaining Phase 4 workflows, then implement local Supabase migrations, authentication, RLS and transactional inventory. Continue customer, pharmacist, rider, Firebase and isolated OrientRx-LM development incrementally.

## Phase 5 backend development
New local-only Supabase SQL and configuration under supabase/; seven migrations, 84 unexecuted pgTAP assertions. No live Supabase connection or migration. See [backend setup](docs/architecture/backend-foundation.md), [database schema](docs/architecture/database-schema.md), [RLS](docs/security/rls-policies.md) and [Phase 5 test evidence](docs/testing/phase5-milestone.md). Optional connected_main.dart entry points are source-only until Flutter and local backend tests succeed; the default app remains mock.
Run dart run scripts/smoke_backend.dart (20 backend contract checks; 181 total with earlier suites) and dart run scripts/check_backend_sql.dart (static structure only).


## Phase 5B local verification

Use the [Windows setup guide](docs/setup/windows-development.md), [Flutter troubleshooting](docs/setup/flutter-sdk-troubleshooting.md) and [local Supabase guide](docs/setup/local-supabase.md). Run from repo root in an authorized PowerShell developer session:

```powershell
./scripts/check_environment.ps1
./scripts/run_regression_tests.ps1
./scripts/start_local_backend.ps1 -ConfirmDisposableLocal
./scripts/verify_database.ps1 -ConfirmDisposableLocal
./scripts/test_inventory_concurrency.ps1 -ConfirmDisposableLocal
./scripts/run_flutter_checks.ps1
```

Local scripts refuse linked projects and unrecognized Docker endpoints. The concurrency test retains only unique synthetic fixtures in a disposable local database. The explicit connected launch scripts require a local publishable key and pgTAP to pass first; they are not full business UIs. No automatic reset or deployment.

Current evidence: [Phase 5B report](docs/testing/phase5b-milestone.md), [DB runtime results](docs/testing/database-runtime-results.md), [source security audit](docs/security/database-security-audit.md), [connected verification](docs/testing/connected-app-verification.md). 181/181 domain checks re-executed; seven SQL migration sources, 42 declared RLS tables, 84 database assertions prepared but not executed. Flutter cache, Docker and CLI/network remain blockers. CI workflow is source only, not run. No hosted credentials required for these checks.


## Phase 6: connected reads and CI

Current partial development milestone 0.6.0. Typed read contracts for retail listings, branch inventory and customer-owned orders are tested with a fake gateway; connected viewer source uses them, but Flutter and real local authentication remain unverified. No connected transaction forms, Rx fulfillment or live deployment enabled. 212/212 domain checks executed; 84 pgTAP assertions still unexecuted locally. CI now has separate Dart, Flutter, DB, transactional and limited security jobs, including actual Auth/REST and two-session inventory scripts. See [CI](docs/development/ci-cd.md), [GitHub workflow](docs/development/github-workflow.md), and [Phase 6 evidence](docs/testing/phase6-milestone.md). Development branch preserves partial work; main remains prior verified snapshot.



Phase 6 source commit `9ea72b478fe09b2f60ff6c341f6c45853cb54221db7d54f3e28d69f1eca27598`; [draft PR #1](https://github.com/Ir786106/Orient-Plus-Pharmacy/pull/1). [Actual CI run](https://github.com/Ir786106/Orient-Plus-Pharmacy/actions/runs/52581861990) failed while fetching the exact commit, before any test/build/migration ran; see [evidence](docs/testing/end-to-end-results.md). No false pass or production readiness claim.

## Phase 6B runtime checkpoint
24 checkout draft checks added; cart preparation is not an enabled connected checkout. Exact revision guard and explicit database test manifest prepared. GitHub Actions runs 52581861990 and 52582369131 failed at checkout. The local Windows Flutter cache and Docker daemon remain blocked. All 84 database assertions are unexecuted. See docs/testing/phase6b-milestone.md and docs/development/git-checkout-recovery.md.

## Native demo application builds (0.6.2)
Native scaffolding generation and build workflow prepared for Android customer/admin and Windows customer/admin. The default app entry point stays synthetic; no production signing. Five Node packaging fixture checks pass, but no real APK or portable ZIP produced locally. See docs/build/android-build-guide.md, docs/build/windows-build-guide.md and docs/build/distribution-guide.md. GitHub Actions run 52584542123 failed at checkout; named event ref and strict immutable source verification prepared.

CI recovery correction: the named-ref attempt confirmed a SHA-1 client / SHA-256 server mismatch. Both workflows now use a fresh matching-object-format Git repository and verify the exact event revision before checkout. An isolated local SHA-256 Git fetch fixture passed; remote builds are still pending. No downloadable binaries yet.

Phase 6C CI runtime breakthrough: exact SHA256 checkout succeeded, Dart and limited security verification passed, all seven local migrations applied and 84/84 pgTAP assertions passed (run 52748478079, job 163259145871). Actual Auth/concurrency and native packages remain separate pending gates. No production connection.

Verified customer preview downloads are available from https://github.com/Ir786106/Orient-Plus-Pharmacy/actions/runs/52748478128 (tested revision 0ec71f5): Android debug artifact ID 18239422881 and Windows portable artifact ID 18239764312. Real demo builds, signature/package checks passed; not installed/launched. Admin two widget test failures under actual CI were fixed in test navigation/scroll interaction without removing assertions; next CI must verify. Separate CI real Auth/REST 24 checks and stock concurrency passed. No production release.

Connected web compile on d90965d: default customer demo web build succeeded; connected_main.dart failed at SupabaseGateway .match(equals), nullable Map<String,Object?> not assignable to Map<String,Object>. Added validatedEqualityFilters in shared core; rejects null/blank predicates, returns immutable non-null map, preserving filters. Gateway now passes validated map. Five new regression checks pass; full standalone suite rerun 241/241, core analysis clean, static SQL unchanged. Both corrected admin widget tests were published at 3192885; this checkpoint includes them. Real connected build and admin artifact verification are still pending; no clinical or payment mutations enabled.
