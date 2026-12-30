# Native artifacts — development only
The application-builds workflow runs two Android and two Windows jobs on matching operating systems. All jobs verify git rev-parse HEAD equals the immutable event SHA before executing. Artifact uploads occur only after actual package validation; final job rehashes four artifacts against their manifest, checks version, role, mode, source revision and path, then uploads BUILD_MANIFEST.json. No production release or signing keys.

Expected outputs (not generated yet):
- dist/android/OrientPlus-Customer-v0.6.2-debug.apk
- dist/android/OrientPlus-Admin-v0.6.2-debug.apk
- dist/windows/OrientPlus-Admin-Windows-v0.6.2.zip
- dist/windows/OrientPlus-Customer-Windows-v0.6.2.zip
- dist/checksums/ per-job manifests and SHA-256 files
- dist/BUILD_MANIFEST.json consolidated only after all four packages validate

Open the actual Actions run, then Artifacts, after the corresponding successful upload. No download link until an artifact exists. Local dist is ignored by Git; no binary, key or hosted credentials published. Build output and execution status are separate. Default main.dart is synthetic demo mode; connected_main.dart remains opt-in and excluded from native distribution. No dispensing, payment or real customer data.