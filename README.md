<p align="center"><img src="docs/assets/github-banner.svg" alt="Orient Plus Pharmacy" width="100%"></p>

# Orient Plus Pharmacy

**AI-powered pharmacy management and online delivery — one unified application for every role.**

![Version](https://img.shields.io/badge/version-0.7.0--development-0B8F75) ![Flutter](https://img.shields.io/badge/Flutter-Dart-02569B) ![Supabase](https://img.shields.io/badge/Supabase-PostgreSQL-3ECF8E) ![Domain checks](https://img.shields.io/badge/domain%20checks-293%2F293-0B8F75)

> Development prototype. Default build uses synthetic data. No real prescriptions, dispensing, payments or customer records. Connected read-only mode is experimental; production acceptance is not complete.

## Download application

The official distribution target is **one unified Android APK and one Windows portable ZIP**. See [GitHub Actions](https://github.com/Ir786106/Orient-Plus-Pharmacy/actions/workflows/application-builds.yml) for current verified build artifacts and [Releases](https://github.com/Ir786106/Orient-Plus-Pharmacy/releases) for published packages. Do not mistake historical v0.6.2 separate role builds for v0.7.0 unified builds. Release links are added only after real assets exist.

## Architecture

![Conceptual role-routing animation; not an application screenshot](docs/assets/architecture-diagram.svg)

One Flutter codebase, common Material 3 design system, Riverpod scoped state and GoRouter routes. Supabase Auth is the sole identity provider; PostgreSQL/RLS remains authoritative. Firebase notifications are planned. A role workspace is not proof of backend privilege.

| Workspace | Current source status |
|---|---|
| Customer | Existing home, search, catalog and cart reused; Rx upload and checkout remain gated |
| Owner / Super Admin | Existing admin modules reused: inventory, FEFO, POS, procurement, CRM, finance, workforce, transfers, settings |
| Cashier / Inventory / Accountant | Restricted demonstration POS, inventory and financial pages |
| Procurement / HR / Auditor | Existing relevant demo pages, permission-scoped |
| Pharmacist / Rider | Restricted empty workspace; secure prescription review and assigned delivery workflows pending |
| Other staff | Restricted workspace foundation |
| Connected mode | Supabase sign-in and RLS-visible scope resolution; customer catalog/orders and scoped inventory reads; no transaction writes |

## Verification

- **293/293** Dart standalone checks (241 previous + 52 new workspace checks), core analyzer clean.
- **5/5** native packaging fixtures passed. Actual unified UI builds are pending current CI.
- Prior Phase 6C [verification run](https://github.com/Ir786106/Orient-Plus-Pharmacy/actions/runs/52750213251) all six jobs successful; [native run](https://github.com/Ir786106/Orient-Plus-Pharmacy/actions/runs/52750213213) all five jobs successful. New revision requires independent verification.
- Earlier disposable Supabase CI: seven migrations, 84 pgTAP assertions, separate-identity REST/Auth, concurrency and schema lint passed. No hosted migration performed.

## Develop locally

```sh
cd apps/orient_plus_app
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
```

Default is a clearly labeled demo. Configure explicit ORIENT_BACKEND_MODE, SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY only for authorized local development. Do not put service-role secrets in Flutter or source control. See [local setup](docs/setup/local-supabase.md), [authentication](docs/architecture/authentication.md), [authorization](docs/architecture/role-routing.md), [Android](docs/build/android-build-guide.md), [Windows](docs/build/windows-build-guide.md), [web](docs/build/web.md), and [release process](docs/deployment/github-release.md).

```text
apps/orient_plus_app/    Official unified application
apps/admin_app/          Reused legacy admin feature source
apps/customer_app/       Reused legacy customer source
packages/core/           Domain rules and workspace resolution
packages/design_system/  Material 3 UI and responsive shell
packages/data_access/    Supabase adapter
supabase/                Versioned local migrations and security tests
scripts/                 Regression and native package verification
docs/                    Architecture, setup, testing and roadmap
```

## OrientRx-LM

Planned original scratch-trained 45–50M parameter research Transformer and custom tokenizer, OCR evidence extraction, strict structured drafts, and human pharmacist verification. No external API wrapper, fabricated extraction or autonomous prescriptions. Model training/evaluation is not yet complete. Real patient documents must never enter the default training pipeline.

## Security and roadmap

Deny-by-default scope, private prescription storage, transactional inventory and explicit clinical authorization. No production release, signing keys, patient data or hosted migrations committed. See [status](PROJECT_STATUS.md), [roadmap](DEVELOPMENT_ROADMAP.md), [changelog](CHANGELOG.md) and [contributor instructions](AGENTS.md). License status not established; do not assume an open-source license. Actual app screenshots and recordings pending runtime capture.
