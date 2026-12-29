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
