# Changelog
## 0.6.2 - 2026-12-30 (partial native build readiness)
- Re-ran 236 domain checks; core analysis clean. Five native packaging fixture tests passed.
- Set both app versions 0.6.2+62; added original-app native scaffold generation, icon/splash branding, Android/Windows CI, package verification and checksums.
- Checkout now uses named event ref with exact event SHA guard. Previous CI failed at checkout; no runtime builds or database assertions executed. No hosted changes.

## 0.6.1 - 2026-12-29 (partial runtime readiness)
- Re-ran 212 baseline checks, added 24 immutable scoped checkout draft checks; 236/236 total. Core analysis clean.
- Added exact event checkout revision guard, explicit three nested pgTAP suites and manifest check. Prior CI runs failed before substantive checks.
- Docker CLI discovered, daemon inaccessible; Flutter cache denied, database and connected runtime unverified. No mutations enabled or hosted/deployment changes.

## 0.6.0 - 2026-12-29 (partial business integration)
- Published verified Phase 5B checkpoint on development/phase-6; added ongoing GitHub policy and local-only CI jobs, actual-session concurrency and Auth/REST scenario scripts.
- Added strict typed connected read repositories for retail catalog, branch inventory and customer orders; connected viewer source updated; 31 new domain checks, 212/212 total. No database or Flutter runtime verified locally.
- No hosted Supabase or production deployment. CI and business acceptance remain pending.

## 0.5.1 - 2026-12-29 (partial activation milestone)
- Added corrective SQL integrity/Storage policy migration, 43 additional pgTAP scenarios, separate-connection concurrency test, PowerShell diagnostics/setup/test/launch scripts and local-only CI workflow.
- Re-executed 181 domain checks; core analyzer and Dart formatter exit 0. Seven SQL sources pass static structure check only; 84 database assertions remain unexecuted. No Flutter or local DB runtime due to execution restrictions and unavailable tooling.
- Updated Windows setup, security audit, verification evidence, traceability and roadmap. No hosted changes, production deployment or remote push.

## 0.5.0 - 2026-12-29 (partial development foundation)
- Added six PostgreSQL migration sources and local synthetic fixtures; scoped authorization, inventory/transfer, order/clinical gate, administration, procurement and POS foundations.
- Added optional Supabase SDK gateway and connected app entry points, explicit environment configuration and 20 backend contract checks.
- Regression baseline 161/161; 181 total domain checks passed. Static SQL structure check passed; all 41 database assertions, migrations and Flutter UI verification unexecuted/blocked.
- No hosted Supabase changes, remote push or deployment.

## 0.4.0 - 2026-12-29 (development milestone)
- Added branch-scoped demo role policy, workforce/branch registry, reservation-aware single-ledger transfers, attendance/leave, generic notifications, organization settings and append-only audit.
- Added eight admin route sources, dashboard counts, legacy controller checks and audit hooks; admin clinical-review access denied.
- Baseline 94 checks rerun; final 161 domain checks passed, core analysis no issues. Flutter SDK lock remains blocked; frontend not compiled or visually verified.
- No push, live migration or production service connection.

## 0.3.0 - 2026-12-29
- Added single-branch procurement supplier and PO workflows, partial lot receiving integrated with inventory, safe purchase returns and supplier balances.
- Added synthetic CRM linked to POS, feedback, illustrative loyalty and ledger-derived reporting with explicit missing cost/profit data.
- Added four admin routes and scrollable desktop navigation; Flutter compilation/widget verification remains blocked.
- Executed 94 domain smoke checks (35 existing, 59 new); all passed. Core analyzer reported no issues.
- No live backend, production operation, security bypass or push.

## 0.2.0 - 2026-12-29
- Added typed medicine registry, batch ledger, FEFO checkout, reason-coded quarantine/recall and full demo return.
- Expanded admin dashboard, catalog CRUD, inventory, POS and receipt/history interactions, shared UI primitives and mobile navigation.
- Added and ran 28 operations smoke checks; core 7 checks also passed. Flutter lockfile permission blocker confirmed through real command attempts.
- No production connection or real financial/clinical action.
## 0.1.0 — 2026-12-29
- Initialized local monorepo and configured existing Git remote.
- Recovered Windows execution after user repaired incorrect .git folder ownership; sandbox remains protected.
- Added shared Flutter Material 3 foundation, synthetic catalog, adaptive admin/customer routes, initial dashboard and customer cart.
- Added provisional requirements traceability, roadmap, architecture decisions and public configuration template.
- No remote push, live data integration, clinical AI training or production deployment performed.

Phase 6C corrective checkpoint: confirmed CI SHA-1/SHA-256 mismatch; added matching-format Git fetch with immutable event verification. Isolated fixture passed; no remote runtime success claimed.

CI exact SHA-256 checkout passed across nine jobs at commit 0ec71f5d2771023df4acce3d3ea979e67e49e3c541dcd3c1a8e220e8c55a2b4f. Verification run 52748478079: Dart and limited security scan passed; both Flutter dependency resolutions succeeded but analyzer exited 1 on informational-only lints (admin 60, customer material import deprecation). Native admin Android generated scaffold and resolved dependencies, then analyzer stopped on 52 infos. For demo builds, use flutter analyze --no-fatal-infos, preserving reporting and fatal warnings/errors; widget tests and actual package checks remain mandatory. No clean Flutter analysis or artifact claim; informational debt remains to fix.

Admin widget verification on d90965d: three passed, two failed (run 52749277016 job 163261836988). Purchase navigation finder matched duplicate text; POS complete button was below 1280x900 viewport and tap did not hit. Corrected navigation test to verify actual route class and OrientPage title/subtitle, and POS test to use centered Scrollable.ensureVisible, settle layout, assert hit-testable before tapping, and retain real receipt confirmation. No tests removed or disabled. Both test files formatted; actual corrected Flutter tests pending next CI. No new backend writes.

Connected web compile on d90965d: default customer demo web build succeeded; connected_main.dart failed at SupabaseGateway .match(equals), nullable Map<String,Object?> not assignable to Map<String,Object>. Added validatedEqualityFilters in shared core; rejects null/blank predicates, returns immutable non-null map, preserving filters. Gateway now passes validated map. Five new regression checks pass; full standalone suite rerun 241/241, core analysis clean, static SQL unchanged. Both corrected admin widget tests were published at 3192885; this checkpoint includes them. Real connected build and admin artifact verification are still pending; no clinical or payment mutations enabled.

## 0.7.0 - Unified app development (partial)
- One distribution app; reused role-specific legacy feature libraries and responsive shared shell.
- Centralized mock scope and connected RLS-visible workspace resolver, 52 new checks.
- Unified native packaging and CI web target; original README brand graphics.
- No production or connected transaction acceptance; runtime verification pending.
- Verified Phase 7 synthetic prerelease v0.7.0-demo published from 0aa1369: actual unified debug APK and unsigned Windows runtime ZIP, checksum manifest, notes. Exact CI 7/7 verification and 4/4 native/release jobs passed. Actual web and widget tests pass; device launch and production acceptance pending.


## Unreleased — 0.8.0 Phase 8A partial (2026-12-31)
- Local Windows execution recovered; added provider identity transport contract and 20 new passing mock contract checks; existing 293 checks rerun, core analysis clean. No verified Firebase/Supabase dual login, payment gateway or clinical AI.


## Unreleased — Phase 8A.3 CI/CD repair (2026-12-31)
- Separate routine artifact builds from intentional tagged development publication. Source version read from unified pubspec, exact SHA fetch first with verified-ref fallback, artifact run-attempt isolation, checksum and version gates, existing-release no-op only for identical bytes. Added 14 release-policy fixture tests. Existing demo assets unchanged; no new release or version bump.

## Phase 8A - private identity registry checkpoint (2027-01-01)
- Added migration 20261231000800_provider_identity_registry.sql: exact provider/issuer/subject namespace and private, RLS-enabled registry tied to existing profile UUIDs, constrained uniqueness and revocation; no client or generic service-role access.
- Added 16 disposable pgTAP assertions and extended the explicit database manifests/runners and CI. The total is now 100 planned assertions; 84 were previously CI-verified, new runtime verification pending.
- Existing authorization and profile provisioning are intentionally unchanged. Firebase third-party activation, canonical-only provisioning, server token verification, consent-based linking, and effective RLS/RPC/storage migration remain gated.
- WSL status/list access denied; WSL version option unsupported. Docker client/Compose installed but no engine connection, configuration denied. No local database migration executed. Local Git is unborn, do not reconstruct history.
- See docs/architecture/provider-identity-registry.md for constraints and remaining safety gates.

## Phase 8QA - Master V4 initial audit and early review checkpoint (2027-01-01)
- Verified baseline cd45d04e3c3aefee874233c96acb3df20e366647f361619c01a259c3bb9e53dc. PR #3 had identical source/base to PR #1, no unique changes; owner authorized closure; closed unmerged, branch preserved. Primary PR #1 draft.
- Added six testing documents: source audit, 32 top-level surfaces, 26 grouped features, known issues, manual scenario cases, owner UAT/install guide. No personal acceptance or total completion percentage claimed.
- Fixed source-confirmed login validation (blank sign-in and malformed password reset); added two mock-gateway widget tests. Expanded role entry coverage to all 14 roles and added one mobile customer browse/cart/checkout-gate test. Exact-source widget rerun pending CI. No clinical/payment/auth identity activation.
- Local Flutter version/devices and actual Chrome startup attempt did not complete, were stopped. Direct Dart available; local device/startup unverified. WSL/Docker blockers from prior session remain unresolved; use CI.
- Existing v0.7.0-demo unchanged; new review artifacts requested through ordinary exact-source native CI, not release publication. Canonical provisioning/resolver/RLS migration remains next security milestone.

## Phase 8B.1 - canonical native lineage checkpoint (2027-01-01)
- Ninth additive migration preserves existing profile UUIDs and native deletion protection by backfilling restricted native bindings before dropping the direct profile FK to auth users. Native signup atomically creates the profile and lineage; a collision rejects rather than links. Independent canonical profiles no longer require fabricated auth users.
- Added owner-only private post-verification lookup: exact provider/issuer/subject comparison, native lineage and ban check, mapping revocation and deployment-issuer match. This is not a JWT verifier or a connected session resolver; no external provisioning/linking, account-wide disable or policy/RPC/storage migration is enabled. Existing 48 direct native authorization references remain a hard gate.
- Added 22 rollback-scoped pgTAP assertions (122 total planned), explicit CI and local test manifests, and updated immutable migration inventory (343 domain checks including 30 lexical checks). Local 343/343 Dart checks, core analyzer clean, 19/19 Node fixtures, static SQL structure passed (9 migrations, 42 public tables, 37 controlled definer declarations). Runtime SQL acceptance pending isolated CI.
- Latest review build at 45a35a73dbc2a5c0cd8126e79794e633ead5cdc3bbf10688b269a7b742ec5d63 remains verified: native and verification CI passed; no new app source binary, version or release. Windows Git transport still fails Schannel SEC_E_NO_CREDENTIALS; GitHub CLI reports invalid token. Connector retrieved CI archive references but local transfer failed; no verified local package installed. No hosted database/provider changes.

## Phase 8V6 — 0.7.1+71 demonstration release candidate (2027-01-01)
- Owner requested reviewed development checkpoint merge into main (default branch retained), version-matched demo publication via existing owner-only tag workflow, verified application delivery and portable installation where available. Existing v0.7.0-demo remains immutable. No hosted configuration or clinical/payment activation.
- Prior verified development source 66334e66c5e538a87337eda0d6fb6551f93ce3a6b9eeefbb53a45ea0596e5a2e (53126891887, seven jobs): 343 Dart checks, 122 pgTAP, 24 widgets, five web builds and 19 Node fixtures. Native review revision 45a35a73 (53124764205, 3/3) had both packages delivered and checksum verified locally; process start without visible window, manual acceptance pending.
- Bump unified version to 0.7.1+71; add exact main-history gate to release policy and release installation guide asset. Require new exact-source verification/native builds and PR merge, not reuse old binaries. Owner creates new unused tag v0.7.1-demo only after source is included in main. No tag or new release claimed at preparation.

## V8 — Premium public experience (0.7.2+72 candidate)
- Implemented original Flutter medical illustrations, native first-run onboarding with local non-sensitive completion, web/public landing, responsive sign-in/signup-preview/recovery, search/filter from existing synthetic catalogue, explicit demo role-picker separation, Urdu/RTL onboarding and reduced-motion controls.
- Connected login still uses existing opt-in Supabase AuthGateway and trusted workspace resolution; external Firebase/Google, registration, account linking, secure uploads, clinical and payment writes remain disabled. No private provider configuration or production changes.
- New widget tests require actual Flutter CI; local SDK invocation remains blocked. Documentation: docs/design/experience-v8.md. No screenshot, device launch or new release claimed for this candidate.

## 0.7.2 - V8.1 service information checkpoint (2027-01-02)
- Added responsive delivery and payment availability section and navigation in the synthetic public landing. No real transactions enabled.
- Local 343 domain and 21 packaging checks passed; new widget assertions pending Flutter runtime verification.

## V9.1 - authentication entry checkpoint (2027-01-02)
- Native AU01–AU05 replaced four onboarding steps with three and separate welcome; returning signed-out login, guest isolation, connected no-fallback entry.
- AU14 recovery instruction surface and fail-closed AU08 staff assurance surface. Provider callback, genuine MFA, backend assurance and canonical onboarding remain blocked. Local 343 domain and 21 packaging checks passed; Flutter verification pending.

## V9.2 - 2027-01-02 (registration preflight, partial)
- Validated owner-supplied Android/iOS/Web client registrations offline; prepare ignored option draft with no SDK activation. Eight new offline validation tests (29 total Node fixtures), 343 existing Dart checks passed; core analysis and static SQL passed.
- Fixed unified Flutter non-const constructor analyzer diagnostic from V9.1; exact-source Flutter rerun pending. No hosted changes, native build, live auth or release.

## V9.3 - 2027-01-02 (public information preflight)
- Added bilingual public static site, 30 direct HTML pages, legal drafts, no live account forms, original logo, isolated Firebase Hosting configuration and seven static tests. Prior V9.2 8/8 push and PR, 3/3 native CI passed. Local HTTP blocked by managed socket permission. No new deployment or release.

## V9.4 - 2027-01-02 (environment preflight)
- Added bounded diagnostic/setup scripts and six fixtures; 42 Node and 343 Dart checks pass, core/static SQL clean. Local environment audit actually returned blocked readiness. V9.3 native passed, database startup port conflict, exact-source failed-job rerun requested. No environment installation, hosted or release changes.

### V9.5 environment recovery checkpoint (partial)
- Added actual supported repair/install routes with bounded execution, redacted checkpoint/health, owner launcher, guarded disposable local services and demo emulator smoke. Repair mode and corrected Resume attempted; managed permissions/network prevent local runtime acceptance. No new production release.

### V9.6 permission-aware owner recovery (partial)
- Added isolated administrator feature/kernel phase and normal-user bootstrap, PowerShell discovery/fallback, UAC decline/restart handling and distinct environment/service/acceptance exit codes. Actual managed recovery remains blocked; confirmed prior CI and new local automation tests. No production release.
