# Continuous verification (local-only CI)

`local-verification.yml` runs on main/development push, PR to main, or manual dispatch. Standard hosted Ubuntu runner, read-only repository permissions, no persisted checkout credentials or hosted secrets, cancel superseded runs. Separate Dart, Flutter app matrix, database, transactional (after DB) and limited source security jobs. Actions use version-controlled major releases; CLI 2.x family is selected to preserve current TOML config. Exact resolved tool versions and dependency lockfiles need runtime verification. Standard runners on public repos do not require paid larger runners.

Fresh local Supabase starts on each DB runner; no link, reset, hosted connection or deployment. The 84 pgTAP assertions cover negative RLS, transfers, receiving, POS and order holds. CI concurrency test uses two actual local psql sessions and requires measured lock waiting, single winner, balance/ledger, rollback and idempotent retry. Auth/REST test uses generated synthetic local credentials and the local public API key, verifies two real signups/password logins, own profiles, lack of privileged roles, inventory isolation, order/cancellation, duplicate key, server price and Rx hold. Tests require local signup/login configuration; no production Auth settings modified. No credentials printed.

The static source scan checks common key signatures and prohibited tracked paths; not a full dependency or security audit. No local Python executable was available (WindowsApps alias inaccessible), so new Python test scripts are prepared but not executed locally. Do not mark CI passed without returned job conclusions. Inspect actual failure logs before fixing; never disable meaningful assertions.

First CI run actually started but checkout failed on all five runnable jobs; transactional dependency skipped. Exact failure and commit URL in docs/testing/end-to-end-results.md. No completed runtime acceptance.

## Phase 6B revision and manifest gates
All checkout jobs now pin the exact event revision and compare git rev-parse HEAD with GITHUB_SHA. A failed checkout still fails; no fallback. Three SQL suites are enumerated explicitly, with planned counts checked before execution. The second pre-change run 52582369131 failed with the same class of ref error; no runtime work took place. See git-checkout-recovery.md.
