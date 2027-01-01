# V9.2 Firebase registration and authentication setup

This checkpoint validates the owner's existing client configurations offline. It does not log in to Firebase, register apps, initialize the SDK, activate authentication or deploy anything.

| Platform | Expected registration | Current status |
| --- | --- | --- |
| Android | pk.orientpluspharmacy.orient_plus_app | Owner-supplied configuration validated |
| iOS | pk.orientpluspharmacy.orientplusapp | Owner-supplied configuration validated |
| Web | Existing Firebase Web app in orient-plus-pharmacy | Owner-supplied configuration validated |
| Windows | No separate invented registration | Unsupported by this draft until plugin/runtime verification |

## Local configuration

Keep original Android JSON, Apple plist and Web client configuration JSON in ignored `dist/firebase-config/`. Run `node scripts/firebase_registration.mjs` from the repository root. This validates exact project, sender, bucket, registered app IDs, platform identifiers and client key format, then writes an offline `firebase_options.dart` draft in that same directory. It refuses differing existing output and prints no keys. Configuration matching is not proof of live provider access or valid token verification. Never publish the directory or copy live credentials into test fixtures.

Do not create incomplete android/ios directories just to stage config files: native generation skips an existing runner. Once complete native runners and resolved SDK dependencies are available, install matching client configs at android/app/google-services.json and ios/Runner/GoogleService-Info.plist (include it in the Xcode target), and reconcile lib/firebase_options.dart using the official FlutterFire CLI. Verify the registered Android applicationId and iOS product bundle identifier. Do not apply this private draft to synthetic CI builds. FlutterFire CLI has not been run successfully; no platform SDK is initialized.

## Owner actions when the security gate is ready

1. Check Flutter and Dart from your own authenticated Windows PowerShell. Prior agent-side Flutter/cache and Firebase CLI credential-store access failed; do not loosen filesystem ACLs/security to bypass the managed environment.
2. Run `firebase --version`, `firebase login:list`, and `firebase apps:list --project orient-plus-pharmacy` from your authenticated shell. If login is missing, use the browser-based Firebase sign-in yourself. Verify the existing three registrations; do not create duplicates.
3. Check `flutterfire --help` and select the existing platform identifiers/app IDs using supported flags. CLI configuration is pending native runners, tool access and safe dependency resolution. On Windows confirm supported plugin versions explicitly; do not silently reuse Web options.
4. Google Auth Platform: same project, External/Testing, support/developer email, approved test users. Application homepage, privacy and terms should be genuine public pages before production verification; no fictitious URLs. Create/select Web OAuth client with the Supabase project's exact dashboard callback as authorized redirect URI. Add only actual approved web origins. Keep client secret in the Supabase provider dashboard, not source or chat.
5. Supabase Google provider: use the Web client ID/secret, leave Skip nonce checks and Allow users without email disabled. Defer enabling until security acceptance; later configure exact app redirect allowlist and supported deep links. Native OAuth and Windows system browser callbacks require real tests.
6. Firebase Email/Password, email action domains, Supabase Firebase third-party auth, trusted authenticated claim provisioning and staff TOTP all remain disabled at this milestone. No Firebase user can be mapped to a business role by email or self-assigned metadata. First complete verified canonical identity resolution and migrate/test effective RLS/RPC/storage controls (48 direct native references identified previously).

Official references: https://firebase.google.com/docs/flutter/setup ; https://supabase.com/docs/guides/auth/third-party/firebase-auth ; https://supabase.com/docs/guides/auth/social-sign-in/auth-google .

The project remains on Spark / Free; no upgrade or paid services authorized. FCM, analytics, App Check and Crashlytics require separate platform-specific tests and privacy review. Keep clinical content and tokens out of notification payloads and telemetry. No real-data or hosted auth tests have been performed.
