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
