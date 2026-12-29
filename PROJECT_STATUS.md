# Orient Plus Pharmacy - project status
Updated: 2026-12-29

## Current milestone
0.4.0 development milestone - user Phase 4 workforce / multi-branch / administration. Domain implementation and admin frontend source added; Phase 4 acceptance remains partial pending Flutter QA, deeper features and production integration.

## Implemented
- Existing 0.3.0 catalog, inventory, FEFO, POS/refunds, procurement, CRM and partial finance preserved; default BR-MAIN records keep IDs/history.
- AccessPolicy: 13 immutable roles, deny-by-default branch scope, role assignment restrictions and qualified pharmacist clinical gate.
- Workforce/branches: employee IDs, add/edit/deactivate, synthetic contacts, branch assignment, job/department text, manager checks, branch codes and two default branches. Branch closure prohibited pending reconciliation.
- Shared inventory ledger: branch provenance, reservations/free quantity, optional PO unit cost, default branch isolation and branch stock view. One-batch transfer lifecycle, separate approver, dispatch, in-transit, partial/full receipt, discrepancy notes, idempotency, immutable stock movements. Destination cannot receive unapproved or blocked/expired stock.
- Attendance: shifts, overlaps, overnight times, check-in/out and worked duration, leave approval/rejection.
- Notifications: generic branch/role targeting, duplicate prevention, mark/read/mute, per-user preferences; generated from audited UI domain events. FCM interface only.
- Settings: validated organization preferences, invoice/threshold placeholders, appearance and integration status. No safety override. Audit structured attributes and immutable read snapshots. Legacy catalog, inventory, POS and procurement controller audit hooks and coarse action permissions.
- Eight source routes/screens and dashboard KPIs; protected review route hidden for demo administrators. Two clearly synthetic personas enable separate transfer approval, not real authentication.
- New: packages/core/lib/{access_control,audit,workforce,stock_transfers,attendance,system_admin}.dart; apps/admin_app/lib/administration_{state,pages}.dart; scripts/smoke_phase4.dart; docs/architecture/phase4-administration.md; docs/testing/phase4-milestone.md.
- Modified: operations.dart, procurement.dart, admin main.dart/operations_pages.dart/operations_state.dart/procurement_state.dart, app_test.dart, tracking docs and traceability.

## Verification
- Baseline before dependency changes: 94/94 domain checks rerun.
- Final: 7 core + 28 operations + 34 procurement + 25 business + 67 Phase 4 = 161/161 passed; core analyzer no issues; Dart source formatted. Flutter lint package unresolved.
- Flutter metadata 3.47.2, Dart 3.13.2; SDK lockfile read/write-open denied and doctor failed before compilation. No competing visible process. No alternate project SDK found. Flutter pub get/analyze/test/build remain blocked. Widget tests/visual layouts not executed.
- Git files still untracked/no commits (existing repo/history preserved); no push or production connection. Supabase/Firebase/Docker blockers remain from earlier milestone. No secrets, real employee/customer records, actual payments or dispensing.

## Pending / partial
- Rich employee forms, separate department/designation entities, document/emergency metadata UI, advanced filters/pagination, branch closure/reconciliation, branch expenses/comparison, employee identity and credential linking.
- One-batch transfer only; multi-line transfers, reconciliation or return of disputed stock, organization-wide lot recall propagation and real transactional reservation/concurrency remain pending. Legacy POS/receiving/purchasing and CRM remain main-branch only.
- Fixed role matrix; role CRUD/custom grants, authenticated user/branch assignment, granular per-action legacy permissions, server RLS, no production security claim.
- Attendance correction/late/monthly reports and payroll pending; no invasive tracking. Notification priority, related links, inventory alert automation, FCM delivery and persistent preferences pending.
- Settings stored in memory; language, invoice/threshold settings not wired across legacy modules; appearance works by source, not verified. Audit date/filter/export, failed events, server event attribution and tamper-resistant storage pending.
- Online orders, customer checkout, pharmacist/rider app, database schemas and AI service/OrientRx-LM training remain incomplete; source requirements text previously reviewed, figure/per-ID NFR review pending.

## Next milestone
1. Provision approved writable Flutter/cache and package access, compile/analyze/test/build/visual QA at requested widths.
2. Finish partial Phase 4 workflows; backend schema/RLS, transactional inventory and authenticated role claims. Then customer/pharmacist/rider workflows and isolated OCR/OrientRx-LM.
## GitHub publication attempt (2026-12-29)
- User authorized a normal GitHub push to the existing origin. Replaced README.md with the 0.4.0 development overview, setup instructions, verified domain checks and explicit limitations.
- Reviewed the untracked file list and common credential signatures; no matching secret signatures were detected. This is a limited scan, not a comprehensive security audit.
- git ls-remote --symref origin HEAD failed (exit 128: getaddrinfo() thread failed to start); remote history was not verified.
- git add failed: Unable to create .git/index.lock: Permission denied. No commit or push occurred. Git metadata was not modified outside the authorized sandbox. Resume after normal Git write/network access is restored; inspect remote history first, never force-push.

## GitHub publication completed (2026-12-29)
- Authorized GitHub connector confirmed repository write permissions and an empty main branch. Created the README initial commit and published all 55 Git-trackable project files on main with a normal non-force ref update.
- Source publication commit: 4b0831d2a3e37cc316d29ac0a26b5f8243fc6fd4f7a25456b56399c792d751d0
- Verified remote commit file list and byte-for-byte readback of README, admin main, stock transfer core, Phase 4 smoke script and project status.
- Local Git CLI index and network restrictions remain; the local working tree has not been staged or synchronized with the remote commit. No live database or production deployment was performed.
