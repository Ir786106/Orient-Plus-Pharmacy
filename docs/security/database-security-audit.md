# Database security audit - source review only (Phase 5B)

All seven migrations reviewed at source level, including table grants, scoped RLS, security-definer declarations, private helpers and transactional RPCs. Actual role ownership, grants inherited from platform roles, SQL compilation, policy evaluation and concurrency remain unverified. Do not use on a hosted instance or with actual data.

## Table access matrix (42 public tables)

All explicitly revoke public/anon/authenticated grants before narrow grants. No client DELETE. Only own address/notification read insert and own preferences insert/update are granted. Other writes are explicit authorized RPCs or trusted server-only work.

| Table(s) | Authenticated read scope | Write path / remaining risk |
|---|---|---|
| organizations, branches | Active membership / branch role; retail-enabled active entities separately public to signed-in users | Trusted only; retail opt-in intentionally distinct from internal membership |
| profiles, memberships, user_role_assignments | Own profile/membership; own assignments only while active org membership | Trusted profile trigger/assignment RPC; revocation and MFA absent |
| roles, permissions, role_permissions | Fixed non-sensitive role matrix | Trusted only, no custom roles |
| pharmacist_credentials | No client grant | Trusted only; expires/revokes clinical permission |
| audit_logs | Scoped audit.read | Private event writer; no client edits/deletes, limited outcome/reason coverage |
| medicines | Active org member or opted-in retail catalog | Trusted only; org member catalog visibility broader than catalog.read; review field minimization before production |
| inventory_batches, stock_movements, stock_reservations, stock_reservation_items | Branch inventory.read | Locked reserve/release/adjust/transfer/POS/receiving; customer/order UUIDs in reservation metadata need privacy review |
| stock_transfers, stock_transfer_items, stock_transfer_events | Either scoped source/destination inventory.read or readable parent | RPC only; source/destination lock and loss reconciliation |
| customer_addresses | Own row only | Own insert only; no edit/delete workflow |
| orders, order_items, order_status_history | Customer owner or branch orders.read, parent inheritance | Server pricing/reserve/cancel; staff read scope and sensitive item minimization need review; no delivery fulfillment |
| employees | Branch workforce.read | No client write |
| organization_settings | Active org member | Org settings.write RPC |
| notifications, notification_reads, notification_preferences | Target active member/branch; own read and prefs | Read marker/own prefs only; server notification producer absent |
| prescriptions, prescription_documents | Actual order owner or assigned qualified pharmacist | No client mutation or approval; composite parent/customer FK tightened |
| prescription_reviews, ai_model_versions, ai_extraction_jobs, ocr_evidence_spans, ai_extraction_drafts | No direct client grant | Trusted workflow not implemented; AI has no clinical approval grant |
| suppliers | No direct client grant | Trusted only; supplier creation/access interface pending |
| purchase_orders, purchase_order_items, goods_receipts | Branch procurement.read/receive then readable parent | Create/separate approve/receive RPC; returns and payment absent |
| sales, sale_items, sale_allocations, refunds | Branch finance.read or own authorized cashier sale; child follows parent; refunds finance only | Cash sale/refund server computations; payments and invoice issuance pending |

## Definer review

The 35 declarations include three replacements (32 distinct names). Empty search path, schema-qualified access, explicit function revokes and narrow authenticated EXECUTE where required. Private RLS helpers exposed only to authenticated: is_member, allowed, branch_member, retail_available, can_read_prescription, can_read_object. Private require_permission, log_event, new_profile, begin_request, finish_request, move_stock, reserve_order_item, transfer_event, settle_transfer are not browser RPCs. Public transaction RPCs check actor scope or customer/order ownership: assign_branch_role; reserve_stock, release_stock, adjust_stock; create/approve/dispatch/receive/reconcile transfer; create/cancel order; update_org_settings; create/approve/receive purchase; create/refund cash sale. Functions which load a row before checking scope may reveal existence via different errors; normalize errors before production. Runtime function owners and ACLs must be checked in real database catalogs. No AAL2, service role is not a client key, no trusted worker implementation.

## Corrective migration 00700

Composite FKs tie prescriptions to order customer, transfer events to exact transfer item, goods receipts to exact PO/branch/item, sale allocations to exact branch/item. Historical core migrations unchanged. Active-branch membership/role assignment checks strengthened. Restrictive storage policies block accidental permissive access and all client writes for prescription bucket. This does not implement scanned upload, signed URLs, hashing verification, object download auditing, retention or actual clinical approval. Existing data integrity must be verified before any future nonlocal migration.

## Remaining runtime gates

41 original plus 43 new pgTAP assertions prepared; no execution. Tests use separate simulated JWT identities (not real Auth session), independent private tenant, pharmacist qualification and revocation, rider, cashier, auditor, customers, stock and procurement. Real Auth token, API authorization, storage bytes and signed URL tests, all role/operation combinations, concurrent critical operations and reconciliation, and pen-test remain required. Initial quantity seed lacks opening-balance movement; ledger reconciliation needs opening balance migration/design before live inventory. No production security claim.
