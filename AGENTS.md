# Orient Plus Pharmacy contributor instructions

Read PROJECT_STATUS.md before continuing. Preserve existing work and the Git remote.
Use the 19 Medora v2.0 planning documents (MED-02 through MED-20) plus the Orient Plus master specification; the official name is Orient Plus Pharmacy, with OrientRx-LM as the scratch model.
Build phased, tested Flutter apps; share models and design tokens. Use Supabase Auth and PostgreSQL for authoritative operations and Firebase for notifications, supported diagnostics and privacy-approved analytics. Do not duplicate identity.
Use only synthetic development data. Keep AI worker draft-only; never automate pharmacist approval, dose inference, medicine substitution or dispensing. Enforce authorization and transactional inventory server-side. Do not expose service keys, run destructive migrations or release to production without separate authorization. See the GitHub synchronization policy below.
Record actual tests/results, blockers, decisions and next steps in PROJECT_STATUS.md and CHANGELOG.md.

Phase 5: never apply generated SQL to hosted Supabase without separate approval. Default main.dart remains mock; connected_main.dart must opt in, no demo fallback. Execute clean local migrations and distinct-identity negative RLS/concurrency checks before connecting real workflows.

Phase 5B: use the local-only scripts and keep migration history immutable. Run regression, SQL lint/pgTAP, distinct-identity RLS and actual multi-connection tests on a confirmed disposable local stack before enabling business workflows. Do not treat static checks as runtime security. Never use hosted Supabase configuration in local tests or print keys. Flutter analysis/build and real Auth remain mandatory acceptance gates.


## GitHub synchronization (Phase 6 and ongoing)
The user authorizes routine reviewed source commits and non-force pushes to the existing public `Ir786106/Orient-Plus-Pharmacy` repository. For each development session that changes files: preserve work and remote history, execute relevant tests, update README when needed, PROJECT_STATUS.md, CHANGELOG.md and DEVELOPMENT_ROADMAP.md; review all changed files and scan for secrets, patient/employee data, confidential documents and private assets; stage only appropriate files, make meaningful commits, publish to the correct branch and verify remote commit/file readback. Report hash, URL, branch and actual CI status. Use a development branch/draft PR for partial or unverified milestones. Never force-push, overwrite unrelated changes, bypass branch protection or tool authorization/review, deploy or modify hosted Supabase. If any execution or publication route is denied, stop that action, report the blocker and continue independent work. Do not falsely claim local Git staging or runtime checks succeeded. See docs/development/github-workflow.md.

Phase 6B: all CI jobs must verify the exact event revision. Do not replace failed checkout with another revision. Explicitly run every nested SQL suite and confirm test-plan counts. CheckoutDraft is local preparation only; no connected writes enabled until runtime acceptance gates pass.

Phase 6C: native distributions must come from original app code, default synthetic demo entry point, actual platform builds and verified package contents. Do not publish APK/EXE or signing material in source history. Every CI job may check out the named event ref only if actual HEAD exactly equals the intended event SHA; fail closed otherwise.

Phase 7: sole new distribution target apps/orient_plus_app; preserve legacy feature sources/tests until safe migration. Default synthetic demo only. Explicit local/remote mode uses Supabase Auth and server-visible assignments, never mock fallback. A verified synthetic prerelease may publish real artifacts with exact-source and checksum checks; no production or hosted migrations.


Phase 8: maintain one unified production app; target Firebase email/password and Supabase Google, mapped to one canonical account by a verified server boundary. Never merge by email, allow client self-assignment or enable third-party Firebase auth before every effective RLS/RPC/storage dependency is migrated and tested. Payment truth is server-controlled; start COD and approved merchant Raast/bank manual verification, then Safepay sandbox only. No paid infrastructure or real transactions without approval. Preserve clinical pharmacist verification, no customer uploads for model training without authorization, exact-source artifacts and reviewed non-force GitHub synchronization.


Phase 8A.3: ordinary verification and native CI are read-only and must not publish releases. Only an explicitly authorized, newly created owner demo/beta tag matching unified pubspec version may trigger release publication; require exact-source successful development verification/builds, per-platform and combined artifact manifests/checksums, tag resolution and safe existing-release comparison. No tag/release unless separately requested; production signing/deployment remain separate approval gates. Never replace old assets or weaken exact revision checks. Preserve checkpoint branches and keep PR #1 primary/draft until acceptance.

Phase 8 publication: when explicitly authorized by the owner, a reviewed synthetic checkpoint may merge into main via the normal protected PR procedure after exact-source verification and native builds succeed. Keep main the default, retain history, and preserve owner-only tag authorization and release collision protection. Never merge unreviewed clinical or production functionality.

V9.2: keep owner-provided Firebase client configs and generated options under ignored local paths until reviewed native runner/SDK reconciliation. Offline registration validation is not live provider testing. No partial runner directories, duplicate registrations, unverified Windows fallback, private OAuth secret, hosted third-party auth activation or new release.

V9.3: public static information preview may be prepared separately, but no production policy, verified domain, live deployment or provider activation may be claimed before owner approval and verified target/HTTPS/security acceptance. Keep preview non-indexed, no login/forms or real health data. Never deploy unrelated Firebase products.

V9.5: use the single bounded repair_and_setup_all.ps1 entry point and supported installer remediation only. Health and state remain ignored; re-probe on resume, do not bypass UAC, licenses, TLS or security permissions. No destructive reset, adoption of unidentified local volumes, unverified Docker endpoint, hosted provider/config mutation or native release until acceptance gates. Only stop a project-owned stack with reverified identity. Keep Firebase emulator demo-only and connected access fail-closed.

V9.6: only the reviewed windows_admin_setup.ps1 system feature/kernel phase may request ordinary owner UAC; never elevate the whole developer setup. Keep owner bootstrap/admin reports ignored and revalidate at Resume; no execution-policy bypass, forced restart, distribution deletion or generic elevated package installation. Environment exit 0 is not authorization for hosted Auth/business operations, full application or release. Owner UAC and runtime paths require actual evidence.
