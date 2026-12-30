# Native artifacts — unified development only

The application-builds workflow targets one Android and one Windows package for apps/orient_plus_app. Every job independently verifies exact event SHA. After actual APK/Windows build and package metadata checks, the aggregate job hashes both real artifacts and uploads BUILD_MANIFEST.json. The prerelease job additionally requires exact-revision verification workflow success and refuses an existing release.

Expected development outputs (not confirmed until CI passes):
- dist/android/OrientPlus-Pharmacy-v0.7.0-debug.apk
- dist/windows/OrientPlus-Pharmacy-Windows-v0.7.0.zip
- dist/checksums/ per-job manifests
- dist/BUILD_MANIFEST.json

Open the actual Actions run and Artifacts after successful upload. Release assets may be linked only after confirmed publication. Local dist is excluded from Git. Default main.dart uses synthetic mode, no production credentials or real operations. Explicit connected read-only mode remains opt-in; never claim clinical or production acceptance. Historical 0.6.2 separate artifacts are not the new unified release.