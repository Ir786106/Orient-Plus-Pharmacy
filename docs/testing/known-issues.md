# Known issues - Phase 8QA

Severity describes connected-beta impact; unavailable demo operations are intentional safety gates, not claims of observed runtime crashes.

| ID | Priority | Finding | Disposition |
|---|---|---|---|
| QA-001 | P1 | Sign-in submit silently returned on blank email; password reset accepted invalid nonblank email without validation. Source-confirmed. | Corrected input validation; added two widget regressions. CI retest required. |
| QA-002 | P1 | Connected checkout, POS, procurement, workforce and financial operations have no enabled authenticated mutation UI. | Deliberately gated; implement and verify canonical authorization before enabling. |
| QA-003 | P0 | External identity tokens cannot safely use legacy auth.uid authorization. | Registry inert; hosted third-party auth prohibited pending resolver and migration. |
| QA-004 | P0 | Prescription upload/review and dispensing workflow incomplete. | Disabled; no independent AI clinical decisions or bypass. |
| QA-005 | P1 | Local Flutter invocation does not return within bounded probe; SDK package resolution unavailable. Docker/WSL previous task-session access denied. | User-terminal diagnostics; isolated CI for executable verification. No broad permission change. |
| QA-006 | P2 | Four staff roles land on overview-only workspace; delivery assignment, support and branch manager workflows unavailable. | Explicitly restricted UI; future verified implementation. |
| QA-007 | P2 | Connected authorization refresh remounts read-only workspace periodically; user selection may reset. | Review state retention without weakening fail-closed refresh. |
| QA-008 | P2 | Complete Urdu/RTL, keyboard, large text and five-width visual acceptance not performed. | Pending actual device/browser checks. |
| QA-009 | P0 | Payment providers not integrated; no merchant verification or authenticated reconciliation. | Disabled; sandbox only after approval, no real payment flow. |

No observed device startup crashes claimed; runtime startup has not been verified. No hosted schema changes.
