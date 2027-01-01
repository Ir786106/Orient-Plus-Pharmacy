# Phase 8QA application functional audit (initial checkpoint)

Audited baseline cd45d04e3c3aefee874233c96acb3df20e366647f361619c01a259c3bb9e53dc. Unified main defaults to mock mode; explicit local/remote config uses native Supabase Auth, fails closed, and does not fall back. Inspected unified main/app/connected, legacy imported customer/admin pages, role and access contracts, read gateway and RPC names, design shell, existing tests and CI/release workflows. See screen-inventory.md (32 route/surface rows), feature-completion-matrix.md (26 grouped requirements), known-issues.md and manual-test-cases.md. This is a first-pass source audit, not exhaustive interaction acceptance.

Source-confirmed defects: login blank email feedback and invalid reset request; fixed with form-level sign-in validation and email-only reset validation, two fake-gateway widget tests. Expanded role entry widget coverage from four staff roles to all 14 roles, keeping negative customer route test. No security boundary, hosted migration, or payment/clinical control changed.

Baseline historical evidence: run 53122540157 7/7 jobs, 340 Dart checks, 100 pgTAP, 11 widgets, five web compiles, 24 Auth/REST, concurrency. New tests must run on exact checkpoint; do not reuse historical status. Local Flutter version/device probe did not complete; new widget execution/runtime unavailable locally pending CI. No screenshots, native startup or user acceptance claimed.

PRs: #1 and #3 had identical source SHA above and base 9ab3f8ce72df2052464fcb46cd4606ed123f885729d0ce11aafe838fbe7c22e6 (zero unique commits/files). Owner explicitly approved closing #3 only; closed without merge, checkpoint branch/history retained; #1 remains draft.

Next: verified early demo native artifact (unique source SHA, not a connected beta), isolated canonical provisioning and resolver, migrated RLS/RPC/storage, genuine provider sessions, connected workflows, and manual device acceptance.

Local regression re-executed: 340/340 Dart smoke checks, core analyzer clean, static SQL structure check passed (8 migrations, not SQL runtime), 19/19 Node fixture tests. Formatter ran on changed Dart files; Flutter package resolution unavailable locally. New widget tests pending exact-source CI.
