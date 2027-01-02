# Development roadmap

| Phase | Deliverable | Exit gate |
|---|---|---|
| 0 | Specification, repo, local tooling, traceability | Source reviewed; documented blockers |
| 1 | Shared branding, themes and adaptive navigation | Widget and responsive tests |
| 2 | Admin dashboard, products, inventory, POS, orders, finance, settings | Synthetic critical tasks work |
| 3 | Customer identity, catalog, cart, Rx, checkout, tracking, support | Synthetic end-to-end journey |
| 4 | Pharmacist and rider role UIs | Review, dispatch and failure workflows |
| 5 | Supabase migrations, auth, storage, RLS, realtime | Negative role and database tests |
| 6 | Transactional FEFO, POS, orders, purchasing, COD, reconciliation | No oversell; approval and idempotency guards |
| 7 | Firebase Cloud Messaging, supported crash reports and privacy-aware analytics | Generic push only; scope tested |
| 8 | Private OCR, evidence-linked drafts and human review | No unsupported field or approval bypass |
| 9 | OrientRx-LM scratch tokenizer, model, training and comparator | Reproducible synthetic tests and evaluation |
| 10 | Approved FAQ, forecasting and expiry/stock analytics | Human confirmation, privacy checks |
| 11 | Comprehensive security, performance, accessibility and platform testing | Critical defects resolved |
| 12 | CI, staged deployments, metrics, backups, user guides | Approval gates; no production activation without authorization |

Start with a single branch, branch-ready data model, COD and pickup. Payment adapters, real-world pilots, regulated categories and cold-chain support require separate approval.

## Current milestone
Phase 2: core admin medicine/batch/POS simulation implemented and domain smoke checks passed. Flutter preview not verified. Pending: procurement, suppliers, customer/staff/branch/settings modules and online workflows. Phase exit requires running Flutter tests and actual visual checks.
## Advanced admin milestone (2026-12-29)
Supplier/PO, inventory-linked receiving/returns, CRM and ledger reporting implemented with local mocks; 94 domain checks passed. Next: approved toolchain recovery, centralized role and branch scope, staff management, auditable multi-branch transfer architecture, notifications/settings, orders and role portals. Production transactions/RLS and all Flutter QA remain gates.

## Workforce / multi-branch / administration (0.4.0)
Domain and frontend source delivered in partial milestone. Existing regression 94/94 and 67 new checks passed. Complete rich workflow gaps and authenticated server enforcement; compile and visual tests remain required before Phase 4 acceptance.

## Phase 5 backend foundation (0.5.0 partial)
SQL sources and opt-in connected UI/repository contracts prepared; 181 domain checks pass. Acceptance requires local migration execution, negative RLS/concurrency/API tests, actual authentication and Flutter verification before further connected operations. Production remains gated.

## Phase 5B activation (0.5.1 partial)
Regression and source hardening completed, 84 DB assertions and actual-connection test prepared. Environment blocks local startup and Flutter execution. Exit gate remains all local migrations, pgTAP and distinct-identity API/RLS, Auth, concurrency and Flutter tests/builds. Phase 6: only after those gates, verified transactional business integration (order quotes, returns, invoice/COD, selected admin and customer workflows). No production deployment.

## Phase 6 (0.6.0 partial)
Development branch checkpoint 0.5.1 published; CI and typed read integration source prepared, 212 domain checks passed. Exit requires actual CI, SQL/RLS/auth/concurrency, Flutter builds and tested connected transactions/customer checkout. Then licensed pharmacist review and rider integration, Firebase notification lifecycle and OrientRx-LM OCR/draft development. No production deployment.

## Phase 6B (0.6.1 partial)
Exact event revision guard and nested DB tests prepared. 236/236 Dart local checks; checkout draft contract only. Git transport and Flutter/Docker runtime remain blocked. Next restore retrievable Git checkout and disposable backend, execute 84 assertions and real Auth/concurrency, then activate only verified order workflows. No production work.

## Phase 6C — 0.6.2 (partial)
Prepare Android/Windows native demo build pipelines and validate real packages only when Flutter can execute. Five fixture checks plus 236 domain checks pass. Next verify retrievable exact Git revision, Flutter/Android/Windows builds and artifacts; then local Supabase migrations, pgTAP, Auth/RLS/concurrency before enabling real checkout.

## Phase 7 - unified application
- [x] One distribution bootstrap and reusable demo role workspaces.
- [x] Typed server-visible role resolver; 293 local domain checks.
- [ ] Exact-revision Flutter/widget/native/web CI, device install and desktop launch.
- [ ] Real role-session integration, onboarding, scoped staff workflows and secure clinical/rider workflows.
- [ ] Verified synthetic development prerelease with actual binaries; production compliance/signing remain separate gates.

Phase 7 acceptance update: exact-revision CI, unified widget/web/native builds and synthetic prerelease completed. Device launch, connected full role authorization and business operations, pharmacist/rider workflows remain pending.


## Phase 8 recovery and payment milestone (0.8.0 target)
- [x] Provider namespace and canonical account transport contract, local mock regression.
- [ ] Additive identity migration, provider token verification, consent-based linking, negative RLS/RPC/storage tests and real dual-provider login.
- [ ] Connected ordering and business operations, server-calculated totals, transactional reservation and pharmacist review before payment.
- [ ] COD, approved Raast/bank manual verification, Safepay sandbox with signed webhooks, idempotency and reconciliation; wallet/card availability depends on confirmed merchant configuration. No production payments or fees without authorization.
- [ ] Pharmacist/rider, FCM, OrientRx-LM scratch training and evidence-linked OCR; then UX, exact-build verification and prerelease.


### Phase 8A.3 CI recovery
- [x] Diagnose protected existing-release collision and historical checkout/compile failures; separate artifact build and intentional tagged release; local fixture tests.
- [ ] Confirm all seven development checks and three native jobs at corrected exact revision; intentional release remains untriggered until explicitly authorized.
- [ ] Canonical identity migration and verified dual authentication, then connected operations and digital payment gates as previously specified.

### Phase 8A registry checkpoint (2027-01-01)
- [x] Add private provider registry source and 16 pgTAP assertions; preserve all existing profile identifiers and previous migrations.
- [x] Execute eight migrations and 100 pgTAP assertions in isolated CI (53122540157; all seven jobs successful); existing native authorization regression checks passed.
- [ ] Decouple canonical profile creation, implement trusted token verification and consent-based linking, migrate every authorization path, and test revocation and linking races before external JWT activation.

### Phase 8QA early review (Master V4)
- [x] Initial screen/feature audit, defect triage, owner guide, duplicate PR cleanup.
- [ ] Verify new all-role, validation and mobile cart widget tests and new review native artifacts.
- [ ] Actual installed app startup, every screen/manual UAT, connected beta security and business acceptance.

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

### V8.1 public service discovery
- [x] Add clearly unavailable delivery and payment-method previews using shared panels and original illustration.
- [ ] Verify Flutter responsive widget assertions and visual layout; connected delivery/payment remains gated by server acceptance.

### V9.1 authentication wireflow
- [x] Source implementation AU01–AU05, responsive welcome and independent synthetic guest path; connected entry without demo fallback.
- [x] AU08 staff blocked screen and AU14 recovery instruction state; no fake challenge or success.
- [ ] Verify widget tests and manual mobile/desktop screenshots. Complete authoritative provider token verification, canonical identity, MFA backend enforcement, signup/email recovery callbacks, AU10–12 and AU15–16; exact-source native builds and separately authorized release.

### V9.2 Firebase client setup
- [x] Validate three existing registered platform configs offline; prepare private Dart options draft, eight synthetic negative/positive tests.
- [x] Fix V9.1 analyzer diagnostic in source; CI acceptance pending.
- [ ] Reconcile existing registrations with authorized FlutterFire CLI, create full native runners, resolve compatible Firebase dependencies and verify initialization in isolation. Verify Windows support first.
- [ ] Complete trusted canonical provider mapping, all effective authorization gates, genuine customer email action flows, Google OAuth, staff MFA, FCM and platform-specific tests before activation. Exact-source package/release and installation remain separate.

### V9.3 public information and OAuth setup
- [x] Build 15 direct routes in English + Urdu, isolated static preview, policy drafts and seven static checks.
- [ ] Owner/legal/translation review, real browser accessibility/visual and HTTPS preview verification; inspect existing Hosting target, then authorized publication.
- [ ] Confirm Google test user/scopes/client/branding/domain ownership, secure provider secret entry only after canonical auth and authorization acceptance. No hosted Supabase changes or release without separate gates.

### V9.4 reproducible Windows setup
- [x] Read-only actual environment audit, redacted bounded probes and independent regression automation; unify local Flutter test runner.
- [ ] Owner-context WSL/Docker/Firebase/Flutter permission recovery and supported tool installation, real Linux/container/CLI/Studio checks. Run disposable local full runtime suites before connected workflows. Verify exact CI rerun and native artifact acceptance; no new release until gates pass.

### V9.5 - one-click environment recovery
- Implemented bounded master, repair paths and local service gates; validated syntax/automation and executed actual repair attempts. Pending: owner session WSL/Docker, supported SDK/CLI access, verified new disposable database and Auth integration, full native builds and exact-source checks. Keep connected business, production and release gated.

### V9.6 owner prerequisite recovery
- Two-stage launcher and tested exit decisions implemented; current managed audit/Resume remains permission-blocked. Pending genuine owner UAC, policy/feature and runtime verification, isolated local DB/emulator tests, canonical identity/provider acceptance and exact-source native builds. No release before completion.
