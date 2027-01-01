# V9 authentication wireflow — first implementation checkpoint

Authority: uploaded V9 flowchart and 21-page authentication wireflow (AU01–AU16). The official brand remains Orient Plus Pharmacy. UI examples inform visual hierarchy and spacing, not copied artwork. Existing original Flutter art and shared theme are retained.

## Navigation implemented in source

Native signed-out first launch: AU01 -> AU02 (find medicines) -> AU03 (prescription preview) -> AU04 (delivery/pickup preview) -> AU05 (separate welcome). Skip goes to AU05; onboarding Sign in goes to AU06. Returning signed-out native users go to AU06. Default web preview starts at the public landing, not onboarding. Completion is a non-sensitive preference only; timeout/retry never grants authentication. Guest browsing uses synthetic catalogue in demo, with no direct workspace actions; connected guest catalogue fails closed because anonymous verified data is not configured. Demo workspaces remain separate explicit synthetic access. Connected session stream and assigned role resolution remain unchanged; staff private data is not mounted until authoritative assurance is integrated.

## AU screen matrix (source status, not runtime acceptance)

All source screens use shared responsive mobile/desktop layouts unless marked blocked. Widget assertions are written but not executed successfully in this local environment. Manual screenshots: none captured for this revision.

| ID | Screen | Mobile / desktop & navigation | Provider/backend status | Tests / limitation |
|---|---|---|---|---|
| AU01 | Splash | Startup preference loading, bounded timeout and retry | Demo preference; connected session stream existing | Widget startup scenarios; runtime pending |
| AU02 | Find medicines | First of three, Next/Skip/Sign in | Synthetic preview | Widget assertions pending |
| AU03 | Prescription | Second of three, Back/Next/Skip | Upload/AI not enabled | Widget assertions pending |
| AU04 | Delivery/pickup | Third of three, Get started -> AU05 | Real fulfillment not enabled | Widget assertions pending |
| AU05 | Welcome | Separate responsive screen, sign in/signup/guest | Connected guest blocked without anonymous catalogue; demo guest read-only | Skip, welcome, guest and width assertions pending |
| AU06 | Login | Existing responsive form; native returning destination | Existing opt-in Supabase native login; Firebase/Google disabled | Existing fake-gateway tests pending |
| AU07 | Login error | Existing generic validation and retry through form | No provider-specific cancellation mapping | Existing tests pending |
| AU08 | Staff MFA | Fail-closed blocked screen, sign out | No genuine MFA challenge or server AAL integration; existing staff read code preserved but not mounted | Gate widget test pending; direct API assurance enforcement pending |
| AU09 | Signup | Existing validated registration preview, customer only | Registration disabled | Existing fake-gateway tests pending |
| AU10 | Email verification | Blocked | Verified provider challenge not integrated | No fake verification |
| AU11 | Verification error | Blocked | Provider challenge not integrated | No fake code |
| AU12 | Account verified | Blocked | Canonical provisioning not verified | No fake success |
| AU13 | Forgot password | Existing email form; generic response | Existing native provider reset request contract only | Fake-gateway validation pending |
| AU14 | Recovery verification | Separate check-email instruction state after gateway request | Not proof of recovery; no reset access | Fake-gateway test pending |
| AU15 | Reset password | Blocked | Scoped recovery callback/update missing | No direct reset form |
| AU16 | Reset success | Blocked | Verified password update not implemented | No fabricated success |

## Security boundaries

No Firebase identity, Google linking, hosted migration, OTP success, connected write, or new release enabled. Staff UI gate is NOT backend MFA enforcement; server RLS/RPC/storage assurance remains mandatory. Provider recovery events and account provisioning require a verified trusted boundary before secure callbacks and private access are accepted. Existing clinical/pharmacy operations preserved; no real data used.

## Verification

Current local regression: 343/343 domain checks, core analyzer clean, 21/21 Node packaging fixtures; static SQL structure only (nine migrations). Dart format clean (missing Flutter lint dependency warning). Flutter test invocation stalled and stopped; Docker engine pipe missing and WSL access denied. New exact-source CI, responsive manual QA, full visual screenshots, native packages and release pending.
