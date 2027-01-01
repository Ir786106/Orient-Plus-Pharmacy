# Production readiness tracking (Master V3, 2027-01-01)

This initial assessment is not an acceptance report. "Partial" means evidence
exists in prior verified development or source, not a measured production result.
"Pending" means no implementation/measurement was verified in this checkpoint.

| # | Concept | Status / next evidence |
|---|---|---|
| 1 | Redis caching | Pending; justify via public-catalog workload; never cache private prescriptions in shared keys |
| 2 | Debounced search | Pending audit; measure request reduction |
| 3 | Lazy-load images | Pending audit; verify viewport behavior |
| 4 | WebP | Pending; licensed/synthetic product image optimization and size comparison |
| 5 | Pagination | Partial; admin demo lists; verify server-side scoped pagination |
| 6 | Eliminate N+1 | Pending; inspect query plans and request counts |
| 7 | Brotli | Pending; verify static web deployment and content encoding |
| 8 | Skeleton loaders | Pending audit; verify actual loading states |
| 9 | Optimistic UI | Pending; restrict to reversible low-risk actions, not payments or clinical decisions |
| 10 | Layout shifts | Pending measurement at target widths |
| 11 | Responsive layouts | Partial; unified app and prior web build; viewport-specific acceptance pending |
| 12 | Empty states | Partial; restricted workspace states exist; verify connected cases |
| 13 | Page transitions | Pending; respect reduced motion |
| 14 | Argon2id password security | Managed auth; do not store custom password hashes; verify provider controls |
| 15 | Secure API keys | Partial; restricted source scan and protected config; runtime secret review pending |
| 16 | RBAC | Partial; prior 84 pgTAP assertions and auth contract; external identity migration pending |
| 17 | SQL injection prevention | Partial; typed SQL RPCs; additional negative tests pending |
| 18 | Rate limiting | Pending; account/IP quotas and webhook abuse checks |
| 19 | Secure cookies | Deployment-dependent; verify secure session storage/cookie flags for web architecture |
| 20 | Horizontal scaling | Pending; measure stateless service workload before adding infrastructure |
| 21 | Background queues | Pending; OCR/notification jobs with retry, deduplication and dead-letter handling |
| 22 | Stateless servers | Pending; verify deployed API session boundaries |
| 23 | Load balancing | Pending; only introduce when justified |
| 24 | Circuit breakers | Pending; external payment/AI service failure tests |
| 25 | Idempotency keys | Partial; prior transactional reservation checks; extend to payments and identity linking |
| 26 | Automatic backups | Pending; verify retention and disposable restore without production changes |
| 27 | Structured logs | Partial; audit ledger exists; redacted operational logs pending |
| 28 | Request tracing | Partial; audit correlation IDs; end-to-end request trace pending |
| 29 | API timeouts | Pending audit; bound retries and propagate failures safely |
| 30 | Integration tests | Partial; prior seven CI jobs including PostgreSQL and actual Auth/REST/concurrency; new identity suite pending |
| 31 | Automatic rollbacks | Partial; transactional rollback verified historically; deployment rollback drill pending |
| 32 | P95 latency monitoring | Pending; no latency values measured |

No paid infrastructure, production monitoring, or deployment was activated during
this checkpoint. No performance metrics or production-readiness percentage claimed.
