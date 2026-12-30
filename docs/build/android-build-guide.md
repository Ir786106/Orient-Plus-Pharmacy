# Android development APKs — Phase 6C
The two existing Flutter apps target 0.6.2+62. The native workflow creates missing Android runners in temporary Flutter-generated projects and copies only Android scaffolding into the original apps in the build workspace. Existing native files are never overwritten. The launcher names distinguish Demo Admin and Demo Customer; application IDs are pk.orientpluspharmacy.orient_admin_app and pk.orientpluspharmacy.orient_customer_app. A project-colored geometric launcher mark and centered pre-Android-12 splash are prepared; platform rendering has not been verified.

On an authorized Linux checkout with Flutter 3.47.2, Node 22, JDK 17 and Android SDK/build-tools, run:
    node --test scripts/native_build.test.mjs
    node scripts/native_build.mjs customer android
Run the admin target in a separate clean checkout. The script resolves packages, analyzes, tests, then invokes flutter build apk --debug --target=lib/main.dart --build-name=0.6.2 --build-number=62. It verifies package name, version, demo label, debug marker and APK signature using Android build tools before copying. Build output is synthetic demo data only. No production signing key or real credentials. Release signing is pending.

Only once an actual APK exists: transfer it to a test device, enable installation from the trusted source only if necessary, then install; or use adb install on a permitted test device. Verify app identity, startup and layout. Never use it to dispense actual medicines. APK generation and device launch remain unverified.

Official reference: https://docs.flutter.dev/deployment/android

CI exact SHA-256 checkout passed across nine jobs at commit 0ec71f5d2771023df4acce3d3ea979e67e49e3c541dcd3c1a8e220e8c55a2b4f. Verification run 52748478079: Dart and limited security scan passed; both Flutter dependency resolutions succeeded but analyzer exited 1 on informational-only lints (admin 60, customer material import deprecation). Native admin Android generated scaffold and resolved dependencies, then analyzer stopped on 52 infos. For demo builds, use flutter analyze --no-fatal-infos, preserving reporting and fatal warnings/errors; widget tests and actual package checks remain mandatory. No clean Flutter analysis or artifact claim; informational debt remains to fix.
