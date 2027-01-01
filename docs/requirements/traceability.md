# Requirements traceability (initial)

Sources: MED-02 through MED-20 version 2.0 planning documentation (extracted text retrieved from Library, diagrams not yet verified), master development prompt. The uploaded 19-file set excludes MED-01.

| Source | Requirement group | Phase | Acceptance evidence | State |
|---|---|---|---|---|
| MED-06 BR-01,04,05; MED-07 FR-06,08–10 | Shared catalog, FEFO batch ledger, purchasing, POS | 2,5,6 | TC-05–07,10,15,17 | Admin mock batch ledger, FEFO POS and refund; smoke tests passed; production pending |
| BR-02,14,16; FR-03,04,07,20,21 | Private Rx review, exact item coverage, approval gate | 3,4,5,8 | TC-04,09,24,25,30 | Rx blocked in demo POS; secure customer upload/review and server gate pending |
| BR-03; FR-02,05,06,07 | Search, quote, cart, pickup/delivery, order | 3,5,6 | TC-05,08,09 | Synthetic search and cart |
| BR-06; FR-12 | Assigned rider, proof, return | 4,6 | TC-12–14 | Planned |
| BR-07; FR-11 | COD, POS invoice, refund and idempotency | 2,6 | TC-11,16 | Planned |
| BR-08,09; FR-01,14 | Role/MFA, branch scope, privacy, audit | 5,7 | Negative access and generic notifications | Planned |
| FR-13,15; MED-13 | Reports, responsive and accessible UI | 1–4,11 | Widget, scaled text, keyboard and layout | Initial adaptive shell |
| BR-11,13,15,17; FR-16–25 | Capture, OCR evidence, safe drafts, dataset, governance | 8,9 | TC-19–31 | Planned |
| BR-12; MED-08 | Own scratch decoder and tokenizer; compare OCR and LoRA | 9 | Trained artifact and frozen evaluation | Planned |
| BR-18; master prompt | Catalog search, FAQ, forecasting, expiry | 10 | Scoped access, accuracy, human confirmation | Planned |
| MED-15,16,17,18 | Security, pharmacy safety, verification, deployment | 5–12 | RLS, backup, incident, compliance gates | Planned |

Detailed per-ID rows, nonfunctional requirements and figure inspection remain discovery tasks. No test is marked passed without execution.

## Advanced admin evidence (2026-12-29)
| Requirement | Evidence | State |
|---|---|---|
| Purchasing BR-01/05, FR-08–10 | smoke_procurement.dart (34/34); existing ledger | Mock domain verified; UI source only |
| Customer CRM (master advanced admin) | smoke_business.dart (25/25 incl. reporting) | POS-linked synthetic profile and feedback; online orders/privacy pending |
| Reports FR-13 | LedgerReport, smoke_business.dart | Receipt/purchase/payment aggregates; COGS/profit unavailable |
| Roles / branch / audit BR-08/09 | Planned branch-scoped RLS and transactions | Pending; no production permissions |

## Phase 4 workforce / administration
| Requirement group | Domain acceptance evidence | Status |
|---|---|---|
| BR-08/09, FR-01/14 permission and branch scope | smoke_phase4.dart | Fixed scoped policy; server claims/RLS pending |
| Workforce and branch management (master Phase 4) | smoke_phase4.dart | Core registry, mock UI source; rich HR workflows pending |
| Inventory branch transfer / reservations | smoke_phase4.dart + smoke_operations.dart | Single-batch workflow, conservation/idempotency; server atomicity pending |
| Attendance, notifications, settings, audit | smoke_phase4.dart | Core mocked behavior; persistent and advanced workflow pending |
| Responsive/accessible admin | admin test sources | Flutter execution blocked; not verified |

## Phase 5 backend foundation
| Requirement | Evidence | State |
|---|---|---|
| BR-08/09 FR-01/14 identity/RLS | 00100, 00500 SQL; pgTAP source | Auth/RLS runtime unverified |
| BR-01/05 FR-08–10 transactional stock/procurement/POS | 00200, 00300, 00600 SQL | Source only; concurrency tests pending |
| BR-03 FR-02/05/06/07 ordering | 00400 SQL and backend contracts | Source and Dart contract tested; database blocked |
| BR-02/14/16 clinical privacy | 00500 SQL, private bucket | Read gate source; upload/verification blocked |
| BR-11/12 AI research | Draft/model/job/evidence SQL | Data contracts only; model not trained |

## Phase 5B verification traceability
| Requirement | Evidence | State |
|---|---|---|
| BR-08/09 FR-01/14 | 00700 security integrity; 28 security pgTAP assertions | Source reviewed; no actual RLS/real Auth execution |
| BR-01/05 FR-08-10 | 15 additional procurement assertions + actual-connection reservation script | Prepared only; PostgreSQL unavailable |
| BR-02/14/16 | Restrictive private Storage guard, qualified reviewer/revocation checks | SQL source only; upload, hashing and signed access pending |
| FR-13/15, MED-17/18 | 181 domain checks rerun, 38 formatted, local CI source | Domain checks passed; Flutter and DB runtime blocked |

## Phase 6
| Requirement | Evidence | State |
|---|---|---|
| BR-03 FR-02/05/06/07 | connected_read.dart / smoke_connected_read.dart | 31 contracts passed (includes branch read and customer order safety); UI source only |
| BR-08/09 FR-01/14 | test_auth_order_ci.py + 84 prepared pgTAP assertions | Real Auth/REST and RLS execution pending |
| BR-01/05 FR-08-10 | test_inventory_concurrency_ci.py | Actual two-session script prepared; not executed |
| MED-17/18 | local-verification.yml, GitHub workflow | CI prepared; verification pending |

## Phase 6B
| Requirement | Evidence | Status |
|---|---|---|
| BR-03 FR-02/05/06/07 | checkout_draft.dart, smoke_checkout_draft.dart | 24 local assertions; no mutation/quote enabled |
| BR-08/09 FR-01/14 | explicit nested suites and manifest | 84 planned, 0 executed |
| MED-17/18 | exact event revision guard | Source only; prior checkout failures unresolved |

## Phase 6C
| Requirement | Evidence | Status |
|---|---|---|
| Platform builds and distribution | native_build.mjs, native_brand.mjs, application-builds.yml | Source prepared; five fixture tests passed; no APK/EXE generated |
| Artifact verification | verify_native_artifacts.mjs | Fixture checksum/identity tests; actual metadata pending |
| MED-17/18 | Named event ref + exact immutable guard | Previous CI failed; new runtime pending |

Phase 6C execution evidence: 84/84 pgTAP assertions passed against a disposable CI Supabase stack at 0ec71f5, all seven migrations applied, schema lint clean. Actual Auth and separate connections pending; no connected mutations enabled.

## Phase 7 unified application
| Requirement | Evidence | Status |
|---|---|---|
| Unified distribution | apps/orient_plus_app, native_build.mjs | Source implemented; native verification pending |
| Role routing | workspaces.dart, smoke_workspaces.dart | 52/52 isolated checks; actual Auth role UI pending |
| Admin/customer reuse | apps/orient_plus_app/lib/app.dart | Existing pages reused; Flutter widget CI pending |
| Pharmacist/rider, clinical safety | Restricted empty workspaces | No real review/dispatch enabled |
| Release and README | CI, docs/assets, README | Conceptual graphics; verified release assets pending |

Phase 7 execution: 293 domain smoke checks, 5 unified widget checks, 84 pgTAP, 24 Auth/REST, transactional concurrency, web and both actual unified packages, checksum validation and release readback passed at 0aa1369. Release is synthetic demo only. Clinical workflow, actual connected staff UI and device startup remain incomplete.

## Phase 8A identity registry
| Requirement | Evidence | Status |
|---|---|---|
| Provider identity namespace and collision protection | 20261231000800_provider_identity_registry.sql; identity_registry.test.sql | Source implemented; 16 new database assertions pending runtime |
| No client identity mapping changes | Private schema, explicit revokes, RLS with no policies | Source implemented; runtime pending |
| Canonical account creation and linking, full authorization migration | provider-identity-registry.md | Pending; external JWT activation prohibited |
