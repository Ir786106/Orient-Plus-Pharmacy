# Phase 6 - 0.6.0 partial acceptance

- Starting local 0.5.1; main 0.4.0 verified. 0.5.1 checkpoint published to development/phase-6, commit d00857bb4804c45a6b546e831bcb490f902dd6f83a43612f2aa3ba9ed8457ae5. Remote migration readback verified. No main update or hosted resource change.
- Baseline 181/181 rerun; 31 new typed connected-read contract checks passed. Total 212/212. Core Dart analyzer no issues. Seven migrations, 42 declared RLS tables, 35 controlled definer declarations, static check only. No SQL changes this phase; preserve prior migration history.
- New read model and repository: retail listing, customer order summary, branch batch; strict field/type/scope/state validation, no demo fallback. Existing connected viewer source adds order history and scoped branch inventory rows. Flutter not compiled.
- CI workflow expanded to Dart, Flutter, DB, actual-connection transactional, and limited security jobs; actual Auth + REST scenario script and concurrent last-unit script prepared. Local Python WindowsApps alias inaccessible; no Python test run. 84 DB assertions remain prepared but not executed locally. No actual Auth, RLS, payment or fulfillment verification. See end-to-end-results.md.
- SDK lockfile access denied; Docker, Supabase/Firebase CLI and psql not on PATH; no repeat install attempts after prior EACCES. Existing blockers remain. No production data or secrets.
- Acceptance partial. CI results must be confirmed before enabling real business mutation workflows. Pharmacist, rider, Firebase and OrientRx-LM implementation remain pending.
