<p align="center"><img src="docs/assets/github-banner.svg" alt="Orient Plus Pharmacy" width="100%"></p>

# Orient Plus Pharmacy

**AI-powered pharmacy management and online delivery — one unified application for every role.**

![Version](https://img.shields.io/badge/version-0.7.2--candidate-0B8F75) ![Flutter](https://img.shields.io/badge/Flutter-Dart-02569B) ![Supabase](https://img.shields.io/badge/Supabase-PostgreSQL-3ECF8E) ![Domain checks](https://img.shields.io/badge/domain%20checks-343%2F343-0B8F75)

> Development prototype. Default build uses synthetic data. No real prescriptions, dispensing, payments or customer records. Connected read-only mode is experimental; production acceptance is not complete.

![Development verification](https://github.com/Ir786106/Orient-Plus-Pharmacy/actions/workflows/local-verification.yml/badge.svg?branch=development%2Fphase-6)

## Download application

**Latest confirmed published release at this checkpoint: v0.7.0-demo** — one unified application for all synthetic roles. [Release page](https://github.com/Ir786106/Orient-Plus-Pharmacy/releases/tag/v0.7.0-demo).

| Platform | Verified download | Size |
|---|---|---:|
| Android | [Download unified APK](https://github.com/Ir786106/Orient-Plus-Pharmacy/releases/download/v0.7.0-demo/OrientPlus-Pharmacy-v0.7.0-debug.apk) | 159,130,268 bytes |
| Windows x64 | [Download portable ZIP](https://github.com/Ir786106/Orient-Plus-Pharmacy/releases/download/v0.7.0-demo/OrientPlus-Pharmacy-Windows-v0.7.0.zip) | 12,210,651 bytes |
| Integrity | [SHA256SUMS.txt](https://github.com/Ir786106/Orient-Plus-Pharmacy/releases/download/v0.7.0-demo/SHA256SUMS.txt) · [Build manifest](https://github.com/Ir786106/Orient-Plus-Pharmacy/releases/download/v0.7.0-demo/BUILD_MANIFEST.json) | |
| Release notes | [RELEASE_NOTES.md](https://github.com/Ir786106/Orient-Plus-Pharmacy/releases/download/v0.7.0-demo/RELEASE_NOTES.md) | |

Release artifacts were built from exact source commit [0aa1369](https://github.com/Ir786106/Orient-Plus-Pharmacy/commit/0aa1369030eeee57f838a0261546431f69510254f41525c9a9d5cdd204a3dd14). APK uses debug/test signing; Windows portable package is unsigned. Installation/device launch not verified. No production release or store publication.

The next version is **0.7.1+71 (synthetic demonstration candidate)**. New artifacts are generated only by successful exact-source CI; the owner-only release workflow publishes the new tag after verification and merge. Check [Releases](https://github.com/Ir786106/Orient-Plus-Pharmacy/releases) and [native builds](https://github.com/Ir786106/Orient-Plus-Pharmacy/actions/workflows/application-builds.yml) for actual availability.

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

[![Verified Phase 7 CI](https://img.shields.io/badge/Phase%207%20CI-7%2F7%20passed-0B8F75)](https://github.com/Ir786106/Orient-Plus-Pharmacy/actions/runs/52753156829) [![Native and prerelease](https://img.shields.io/badge/native%20%26%20release-4%2F4%20passed-0B8F75)](https://github.com/Ir786106/Orient-Plus-Pharmacy/actions/runs/52753156873)

Verification refers to release source revision 0aa1369; Flutter informational lint debt remains.

- **293/293** Dart standalone checks (241 previous + 52 new workspace checks), core analyzer clean.
- **5/5** native packaging fixtures passed. Actual unified Flutter widget tests (5/5), web compilation, Android APK, Windows EXE/runtime ZIP and checksum verification passed at release source.
- Prior Phase 6C [verification run](https://github.com/Ir786106/Orient-Plus-Pharmacy/actions/runs/52750213251) all six jobs successful; [native run](https://github.com/Ir786106/Orient-Plus-Pharmacy/actions/runs/52750213213) all five jobs successful. Phase 7 independently passed all seven verification jobs and four native/release jobs.
- Phase 7 disposable Supabase CI: seven migrations, 84/84 pgTAP assertions, 24 actual Auth/REST checks, concurrent inventory transaction and schema lint passed. No hosted migration performed.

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


### Phase 8 development (unreleased)
The provider identity transport contract is implemented and locally tested (20/20 mock checks); actual Firebase email/password, Supabase Google, canonical mapping and linking remain pending. Planned verified payment methods: COD, approved merchant Raast QR/bank transfer, then Safepay sandbox; cards, JazzCash and Easypaisa depend on merchant support. Live payment collection is not enabled. The latest downloadable build remains the v0.7.0-demo synthetic release above.


### Development artifacts and intentional releases
Ordinary pushes on the development branch run verification and native demo builds; find Android APK, Windows portable ZIP, manifests and checksums in the [Actions artifacts](https://github.com/Ir786106/Orient-Plus-Pharmacy/actions/workflows/application-builds.yml). Names include application version, exact commit and run attempt. They are temporary CI artifacts, not published releases. Only a deliberately created owner demo/beta version tag can initiate the independent release workflow, after exact-source successful verification/builds, matching manifests and approved release gates. See [release guide and checklist](docs/deployment/github-release.md). The existing v0.7.0-demo download links remain valid; no new release is implied by a successful CI build.

### Phase 8A identity checkpoint
The private provider identity registry is source-implemented, with 16 additional database assertions prepared. Existing authentication remains unchanged pending isolated runtime verification and migration of all authorization paths. See [identity architecture](docs/architecture/provider-identity-registry.md). No beta release or hosted provider activation is claimed.

## Phase 8QA early review
- [Functional audit](docs/testing/application-functional-audit.md)
- [Screen inventory](docs/testing/screen-inventory.md) and [feature matrix](docs/testing/feature-completion-matrix.md)
- [Personal testing guide](docs/testing/user-acceptance-report.md) and [known limitations](docs/testing/known-issues.md)
- [Manual test cases](docs/testing/manual-test-cases.md)

Demo checkout, prescription upload and clinical approval are intentionally disabled. No connected beta, live payments, or personal acceptance claimed. The previous exact-source 340/100 checks are historical; updated CI results are tracked in PR #1.

## Phase 8B.1 verified baseline and 0.7.1 release preparation

- [Exact-source Phase 8B.1 verification](https://github.com/Ir786106/Orient-Plus-Pharmacy/actions/runs/53126891887): 7/7 jobs, 343 Dart checks, 122/122 pgTAP, 24 Flutter widget tests, five web builds, 19 packaging fixtures and actual transaction concurrency/Auth/REST tests. Nine database migrations. This is prior baseline evidence, not a claim that the new version has finished CI.
- [Previous review binaries](https://github.com/Ir786106/Orient-Plus-Pharmacy/actions/runs/53124764205) (0.7.0+70): Android and Windows verified and delivered locally. Device installation and visible Windows UI remain unverified.
- 0.7.1+71 adds publication readiness, main-history verification and a release installation guide. The release must be a demo prerelease; no connected beta, real payments, external identity activation, hosted migration or clinical readiness.
- Canonical native lineage and private lookup are implemented in SQL; full authorization migration, trusted JWT verification, Firebase email/password and Supabase Google still gated. OrientRx-LM/OCR training and merchant integrations are pending. See [local Docker and WSL setup](docs/setup/local-supabase.md), [Windows setup](docs/setup/windows-development.md), [development roadmap](DEVELOPMENT_ROADMAP.md), and [release instructions](docs/deployment/github-release.md). Real UI screenshots will be added only after actual capture.


## V8 — Premium public experience (0.7.2+72 candidate)
- Implemented original Flutter medical illustrations, native first-run onboarding with local non-sensitive completion, web/public landing, responsive sign-in/signup-preview/recovery, search/filter from existing synthetic catalogue, explicit demo role-picker separation, Urdu/RTL onboarding and reduced-motion controls.
- Connected login still uses existing opt-in Supabase AuthGateway and trusted workspace resolution; external Firebase/Google, registration, account linking, secure uploads, clinical and payment writes remain disabled. No private provider configuration or production changes.
- New widget tests require actual Flutter CI; local SDK invocation remains blocked. Documentation: docs/design/experience-v8.md. No screenshot, device launch or new release claimed for this candidate.

### Public service information (V8.1 checkpoint)
The synthetic landing page now includes a responsive delivery lifecycle and explicit planned/unconfigured payment-method information. It does not initiate payments, delivery or prescription processing. New widget assertions await exact-source CI; no new public release is implied.

### V9.1 authentication wireflow checkpoint
Native first-launch journey now uses exactly three onboarding slides followed by a separate welcome; returning signed-out users open login. Guest sample catalogue is isolated from demo workspaces. Connected staff assurance is fail-closed in the client; provider MFA, canonical registration and verified recovery callbacks remain unfinished. See [AU01–AU16 matrix](docs/design/authentication-wireflow.md). No new release or screenshot implied.

### V9.2 Firebase client configuration checkpoint
Existing Android, iOS and Web configuration values were validated offline; no public config keys are committed. The private draft is not imported into Flutter and provider activation remains gated. See [Firebase and OAuth setup](docs/setup/firebase-v9.2.md). Eight offline registration checks added; existing domain regression remains 343/343. V9.1 Flutter analyzer diagnostic fixed in source, exact-source rerun pending.

### V9.3 public information site
A lightweight, framework-free public website provides 15 English/Urdu routes (30 HTML pages) with gated account information and draft policies. No connected data or login, no hosting deployed. See [public website and OAuth setup](docs/setup/public-site-v9.3.md). Existing unified Flutter app is unchanged.

### Windows environment preflight (V9.4)
Run `./scripts/setup_environment.ps1` from the existing Windows workspace to obtain bounded, redacted readiness diagnostics; add `-RunRegression` for independent source tests. Local stack starts only with explicit disposable confirmation and verified prerequisites. See [environment recovery](docs/setup/environment-v9.4.md). No system permission bypass or hosted deployment.

### V9.5 Windows one-click recovery

Run `scripts/Repair-Orient-Plus.cmd` in the normal owner session, or use `scripts/repair_and_setup_all.ps1` with Audit, RepairAndSetup, Verify or Resume. See [V9.5 environment recovery](docs/setup/environment-v9.5.md). Actual managed run is partially accepted; no live connected features or release.

### V9.6 permission-aware owner recovery

Double-click `scripts/Repair-Orient-Plus.cmd` from the ordinary Windows owner session. Only the reviewed Windows feature/kernel phase can request UAC; normal development resumes unelevated. No policy bypass or automatic restart. See [V9.6 recovery](docs/setup/environment-v9.6.md). Environment, services, authentication and release acceptance are separate.
