# Database schema and migration order

| Migration | Entities / responsibility |
|---|---|
| 00100 identity | Organizations, branches, profiles tied to auth.users, memberships, immutable role definitions, granular permission map, branch-scoped assignments, qualified pharmacist credentials, audit |
| 00200 inventory | Medicines, batches, stock movements, reservation headers/items, private idempotency records, atomic adjust/reserve/release |
| 00300 transfers | Multi-item transfer header/lines/events, separate approval, dispatch, partial receive and loss reconciliation |
| 00400 orders | Retail opt-in, customer-owned address, server-priced order/items/state history, cancellation/reservation linkage |
| 00500 administration and clinical | Employees, organization settings, targeted notifications, read/preference tables, prescription metadata, assigned reviewer, private bucket, AI jobs/evidence/draft/model registry |
| 00600 procurement/POS | Suppliers, purchase orders/items, receiving, sales/allocations, full cash reversal records |

UUIDs, composite tenant/branch foreign keys, checks, unique request keys, timestamps with timezone, integer PKR minor units and pack-level quantities. Expiry uses Pakistan calendar date; expiry date itself is ineligible. All public tables declare RLS; explicitly deny client direct writes except own address creation and scoped preferences/notification reads. No generated SQL migration has been executed.

Pending normalization: category/brand/manufacturer/variant/barcode histories, departments/designations, employee assignments, branch settings, shifts/corrections, customers/patients/consents, delivery assignments, supplier invoices/payments/returns, actual invoices and payment integration, verified prescription items. Clinical approval is deliberately absent; no AI worker grants. Financial reversal does not re-add stock. Cost/landed cost and valuation remain incomplete.

Phase 5B adds 00700 security integrity (no additional tables; stricter composite FKs and Storage defense in depth). See the source audit and runtime report. All seven migrations remain unexecuted.
