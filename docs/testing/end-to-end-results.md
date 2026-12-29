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
