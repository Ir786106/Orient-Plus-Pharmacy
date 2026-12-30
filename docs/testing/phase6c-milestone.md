# Phase 6C — 0.6.2 partial acceptance
Date: 2026-12-30.
- Re-ran 236/236 Dart domain checks; core analysis clean; static SQL structure check passed, not database execution.
- Five Node fixture tests passed: distinct targets, APK metadata rejection, runtime directory validation, checksum/manifest mismatch detection, launcher PNG/ICO encoding. Synthetic text fixtures are not real APK/EXE artifacts.
- Added native build/scaffold, branding, manifest verification and CI matrix. Both app pubspecs version 0.6.2+62. Generated platform folders remain pending actual Flutter execution. No source replacement, no production signing, no connected mutations.
- Previous CI run 52584542123 final: five checkout failures and transactional skipped. Named event ref with exact SHA verification prepared. No claim of recovered transport.
- Flutter cache denied, Android SDK detected, Windows desktop toolchain not verified; Docker API access denied. Seven migrations and 84 pgTAP assertions remain 0 executed. Auth/RLS/concurrency/connected checkout unverified. All APK/Windows ZIP and launch/install gates pending.

Correction: named-ref run 52747908789 failed 5 checkout jobs; native run 52747908796 failed 4 checkout jobs, zero artifacts. Root cause logged as SHA-1 client/SHA-256 server mismatch. Both workflows changed to initialize matching Git object format, fetch exact event and verify before checkout. One isolated local Git format fixture passed; not a remote GitHub check.
