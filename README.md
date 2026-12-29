# Orient Plus Pharmacy

**AI-Powered Pharmacy Management & Online Medicine Delivery System**

A modular pharmacy operations and online delivery platform designed for Pakistan, using PKR, Flutter and a planned Supabase/PostgreSQL backend. OrientRx-LM is a separate planned research model for evidence-linked prescription extraction, not an autonomous prescribing system.

## Development status

| Milestone | Status |
|---|---|
| Current development version | 0.4.0 - partial Phase 4 |
| Domain smoke checks | 161/161 passed on 2026-12-29 |
| Core Dart static analysis | Passed |
| Flutter analysis, widget tests and builds | Blocked by SDK cache permissions |
| Backend / Firebase / OrientRx-LM | Planned; not connected or trained |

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
scripts/               Standalone domain smoke checks
.env.example           Public configuration placeholders only
PROJECT_STATUS.md      Current milestone and limitations
DEVELOPMENT_ROADMAP.md  Phased development plan
CHANGELOG.md           Development history
```

Planned pharmacist/rider, Supabase and AI directories are not yet populated with executable implementations; Git does not track empty directories.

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
| **Total** | **161/161** |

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
