# Architecture decisions

- ADR-001: Monorepo with four Flutter applications and shared Dart packages. Separate role-specific routes; server authorization remains mandatory.
- ADR-002: Supabase Auth is sole identity; PostgreSQL is authoritative for quotes, stock, invoices, prescriptions and orders. Firebase is notification and supported privacy-conscious observability only.
- ADR-003: Initial frontend uses a separated synthetic catalog repository. Never pass demo data off as actual stock. Checkout and Rx uploads remain disabled until backend gates exist.
- ADR-004: Use integer PKR minor units, explicit batch allocation and transactional FEFO; no client-authoritative stock or pricing.
- ADR-005: Isolated AI worker may produce evidence-validated unverified drafts only. Training source and artifacts separated from customer documents. Model version pins and manual fallback.
- ADR-006: Master prompt supersedes prior Medora branding and palette; bilingual Urdu is required incrementally (not optional for the target ecosystem). Retain original source files. Existing planning documents remain pre-implementation baseline, not evidence of completed work.
- ADR-007: Initial web preview with responsive shell before native platform builds. Use dependency solver and actual tool availability before claiming compatibility.

- ADR-008: Admin OperationsRepository is a typed in-memory simulation; immutable snapshot and provenance enforce demo FEFO, Rx blocking, idempotency and reason-coded quarantine. No real payment, cross-app consistency or production authorization. Postgres remains the future authoritative ledger.
- ADR-009: Branch scope added to the existing inventory ledger rather than separate stock ledgers; legacy sales/PO remain on BR-MAIN. Transfers use one batch per request with separate approval, explicit in-transit and idempotent receipts. Real server transaction is mandatory.
- ADR-010: Fixed deny-by-default mock role policy and synthetic owner/approver personas; never confuse with actual identity. Clinical review requires qualified pharmacist independently of administrator role.
