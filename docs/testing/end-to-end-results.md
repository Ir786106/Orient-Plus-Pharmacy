# End-to-end test evidence

| Gate | Result |
|---|---|
| Dart smoke regression | 212/212 passed (181 existing + 31 new) |
| Core Dart analyzer | No issues, exit 0 |
| SQL structure | 7 migrations, 42 declared RLS tables, 35 definer declarations; source-only check |
| Local migration / pgTAP | 0 migrations executed, 0/84 assertions executed; runtime unavailable |
| Actual Auth / REST customer order | CI script prepared, not executed locally |
| Concurrent inventory | CI two-session script prepared, not executed locally |
| Flutter analyze/test/build | Blocked by SDK cache; no runtime evidence |
| Connected UI | Source changed, no launch/visual verification |
| Phase 5B remote | Published and readback verified; no push-run returned |

All test data synthetic; no hosted Supabase access. CI run evidence is recorded when available. Do not treat static validation, source upload or prepared tests as verified backend security.

## Actual GitHub Actions run
Source commit `9ea72b478fe09b2f60ff6c341f6c45853cb54221db7d54f3e28d69f1eca27598`, run [52581861990](https://github.com/Ir786106/Orient-Plus-Pharmacy/actions/runs/52581861990). Dart, Flutter admin/customer, database and security jobs each failed at checkout (`fatal: couldn't find remote ref`, Git exit 128); transactional job skipped. CI test/build steps were not reached. Readback through authorized repository connector was successful; runner Git transport did not resolve the exact commit. Do not substitute a different ref to claim successful testing. Restore normal commit fetch/visibility and rerun after resolution; no failing tests removed.

## Phase 6B
236 domain checks pass, including 24 immutable checkout draft checks. No live submission or server quote, no actual Auth or clinical fulfillment. Run 52582369131 also failed at exact source checkout; five failures, transactional skipped. Both previous runs executed zero substantive checks.

## Verified CI runtime and artifacts (2026-12-30)
Tested revision 0ec71f5d2771023df4acce3d3ea979e67e49e3c541dcd3c1a8e220e8c55a2b4f. Verification run 52748478079: 7 migrations, 84/84 pgTAP, schema lint, Dart and security jobs passed; transactional job 163260249606 logs PASS actual lock wait, one winner, rollback, balances and idempotent retry; PASS 24 real Auth and REST checks. Native run 52748478128: Customer Android APK 156521612 bytes, debug APK signature scheme v2 verified; uploaded artifact ID 18239422881 archive 75570278 bytes. Customer Windows portable ZIP 11731789 bytes, real runner EXE/runtime/package validated; uploaded artifact ID 18239764312 archive 11720972 bytes. No launch/install verified; no production signing. These are verified remote artifacts, not local dist files. Native aggregate skipped because both admin jobs failed informational analyzer exit. Latest source checkpoint d90965d38e2750ee063953f660ce29f6cda8a91fc8409f3a65bc823fccc45f34 (12 reviewed corrective paths, four byte-matched), runs 52749277016 and 52749276918 in progress. PR #1 updated with actual evidence, draft/unmerged; main and hosted Supabase unchanged. Local user workspace retains runtime blockers. Do not claim latest revision already built.

Connected web compile on d90965d: default customer demo web build succeeded; connected_main.dart failed at SupabaseGateway .match(equals), nullable Map<String,Object?> not assignable to Map<String,Object>. Added validatedEqualityFilters in shared core; rejects null/blank predicates, returns immutable non-null map, preserving filters. Gateway now passes validated map. Five new regression checks pass; full standalone suite rerun 241/241, core analysis clean, static SQL unchanged. Both corrected admin widget tests were published at 3192885; this checkpoint includes them. Real connected build and admin artifact verification are still pending; no clinical or payment mutations enabled.
