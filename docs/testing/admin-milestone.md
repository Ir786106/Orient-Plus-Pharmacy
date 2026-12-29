# Admin operations milestone verification

Date: 2026-12-29. Synthetic data only.

## Executed
- Dart 3.13.2 stable; Flutter cache metadata reports 3.47.2 stable.
- Dart formatting on all changed source/test files (exit 0; package flutter_lints not resolved).
- Dart static analysis on packages/core/lib (exit 0, no issues).
- scripts/smoke_core.dart (7 checks passed, exit 0).
- scripts/smoke_operations.dart (28 checks passed, exit 0).
- Direct Flutter tool snapshot invocation and normal Flutter doctor attempt. Each of doctor, pub get, analyze, test and build web fails before compilation with SDK cache lockfile access denied at C:\flutter\sdk\flutter\bin\cache\lockfile. No Flutter widget or build pass claim.

## Coverage
- FEFO stable batch allocation; expired and quarantined exclusion; receiving; price arithmetic in minor PKR units and basis points.
- Reject oversell, partial mixed-line sale, negative stock, missing reason, duplicate barcode, and Rx checkout.
- Idempotent repeated checkout key; different payload for same key rejected.
- Rx downgrade rejected; refund reversal is full demo-only, returns allocated units to quarantine, recorded once; recall disables stock; no unblock in demo.

## Written, not executed
- Admin dashboard navigation to inventory.
- Desktop POS add/confirm/receipt flow.
- Mobile 390px navigation via More to review.
- Existing design-system and customer widget tests.

## Release gaps
- Package versions not resolved, no Flutter visual/runtime validation; no real payment or auth.
- Server-side RBAC, branch isolation, concurrent transactions, locale/dates, legal tax/invoice rules, actual clinical approval and compliant return SOP remain required.
- In-memory mock snapshot resets on restart; synthetic revenue is not financial reporting.
