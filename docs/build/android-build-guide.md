# Unified Android development APK — Phase 7

The sole new Android target is apps/orient_plus_app version 0.7.0+70, identifier pk.orientpluspharmacy.orient_plus_app. Legacy admin/customer code remains feature source and regression targets, not separately distributed APKs.

On an authorized Linux checkout with Flutter 3.47.2, Node 22, Java 17 and Android SDK/build-tools:

```sh
node --test scripts/native_build.test.mjs
node scripts/native_build.mjs unified android
```

The script creates missing native scaffolding in a temporary runner, resolves dependencies, analyzes, executes widget tests, builds the real default main.dart and verifies APK identity, version, demo label, debug flag and signature. Expected output dist/android/OrientPlus-Pharmacy-v0.7.0-debug.apk. This is test-signed and synthetic only; production signing is a separate gate.

Install only an actually verified APK on an authorized test device and check startup, role navigation and responsive layout. Build success does not imply device installation or launch. See [current CI](https://github.com/Ir786106/Orient-Plus-Pharmacy/actions/workflows/application-builds.yml) and [distribution guide](distribution-guide.md).