# Native build verification results
Date: 2026-12-30. No real artifact generated locally. Native build script and four-target CI workflow authored. Android and Windows native paths absent at baseline, scaffold generator pending execution. Flutter lock access denied, exact local Git revision unavailable.

| Target | Build | Package verification | Installation/launch | Signing |
|---|---|---|---|---|
| Customer Android | Blocked | Not run | Not run | Intended debug/test |
| Admin Android | Blocked | Not run | Not run | Intended debug/test |
| Admin Windows | Blocked | Not run | Not run | Intended unsigned demo |
| Customer Windows | Blocked | Not run | Not run | Intended unsigned demo |

No file sizes, checksums, APK/EXE or download URLs exist yet. Five fixture tests passed, not application tests. Dist contains only local informational manifest/guide.

Named-ref workflow 52747908796 ended: four native checkout failures, aggregate skipped, zero artifacts. Confirmed SHA-1 client/SHA-256 server mismatch. Corrective workflow source now uses explicit matching-format Git init and immutable fetch verification. Local SHA-256 fixture succeeded; actual CI compilation still unverified.

CI exact SHA-256 checkout passed across nine jobs at commit 0ec71f5d2771023df4acce3d3ea979e67e49e3c541dcd3c1a8e220e8c55a2b4f. Verification run 52748478079: Dart and limited security scan passed; both Flutter dependency resolutions succeeded but analyzer exited 1 on informational-only lints (admin 60, customer material import deprecation). Native admin Android generated scaffold and resolved dependencies, then analyzer stopped on 52 infos. For demo builds, use flutter analyze --no-fatal-infos, preserving reporting and fatal warnings/errors; widget tests and actual package checks remain mandatory. No clean Flutter analysis or artifact claim; informational debt remains to fix.

## Verified CI runtime and artifacts (2026-12-30)
Tested revision 0ec71f5d2771023df4acce3d3ea979e67e49e3c541dcd3c1a8e220e8c55a2b4f. Verification run 52748478079: 7 migrations, 84/84 pgTAP, schema lint, Dart and security jobs passed; transactional job 163260249606 logs PASS actual lock wait, one winner, rollback, balances and idempotent retry; PASS 24 real Auth and REST checks. Native run 52748478128: Customer Android APK 156521612 bytes, debug APK signature scheme v2 verified; uploaded artifact ID 18239422881 archive 75570278 bytes. Customer Windows portable ZIP 11731789 bytes, real runner EXE/runtime/package validated; uploaded artifact ID 18239764312 archive 11720972 bytes. No launch/install verified; no production signing. These are verified remote artifacts, not local dist files. Native aggregate skipped because both admin jobs failed informational analyzer exit. Latest source checkpoint d90965d38e2750ee063953f660ce29f6cda8a91fc8409f3a65bc823fccc45f34 (12 reviewed corrective paths, four byte-matched), runs 52749277016 and 52749276918 in progress. PR #1 updated with actual evidence, draft/unmerged; main and hosted Supabase unchanged. Local user workspace retains runtime blockers. Do not claim latest revision already built.

Admin widget verification on d90965d: three passed, two failed (run 52749277016 job 163261836988). Purchase navigation finder matched duplicate text; POS complete button was below 1280x900 viewport and tap did not hit. Corrected navigation test to verify actual route class and OrientPage title/subtitle, and POS test to use centered Scrollable.ensureVisible, settle layout, assert hit-testable before tapping, and retain real receipt confirmation. No tests removed or disabled. Both test files formatted; actual corrected Flutter tests pending next CI. No new backend writes.
