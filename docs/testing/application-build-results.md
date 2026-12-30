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
