# Phase 5 backend foundation — development snapshot

Default admin/customer main.dart remains the synthetic demonstration. Only dedicated connected_main.dart entry points require explicit ORIENT_BACKEND_MODE=local or remote and a Supabase publishable key. No silent fallback. The new orient_data_access package provides the Supabase SDK gateway; the core ConnectedRepository validates request shape and maps transfer/order RPCs. Its fake-gateway contracts were tested, not actual SDK integration.

## Local-only execution
Prerequisites: authorized writable Flutter SDK, installed Supabase CLI compatible with config.toml, running Docker-compatible engine. Official references: https://supabase.com/docs/guides/local-development, https://supabase.com/docs/reference/cli/introduction, https://supabase.com/docs/guides/getting-started/quickstarts/flutter.
Install CLI via the supported method for Windows or a project-local npm dev dependency (verify current version). Never install with unrestricted privileges or link production for local tests.
From project root, after confirming local Docker and CLI:
- supabase start (local only; applies migrations and seed)
- Confirm local endpoint at 127.0.0.1:54321.
- supabase db lint --local
- supabase test db (local, synthetic seed)
Do not use --linked, --remote, --db-url pointing to hosted resources, db push, or any hosted reset. No remote project was changed. The config is hand-authored, not validated by the CLI.

Run mock application normally. To exercise connected UI after migration and test gates, from app directory use flutter run -d chrome -t lib/connected_main.dart --dart-define=ORIENT_BACKEND_MODE=local --dart-define=SUPABASE_URL=http://127.0.0.1:54321 --dart-define=SUPABASE_PUBLISHABLE_KEY=<local-publishable-key>. The key is a client publishable key only, never a secret/service-role key. A real local identity must be created separately; seed contains no login credentials.

## Future integration
Wire existing Riverpod controllers by feature, after SDK compile and RLS tests. Current connected UI supports sign-in/out, password-reset request, profile membership/role scope display or retail catalog. It does not enable business operation forms, registration, invitations, MFA, review or checkout. Firebase remains notifications only; no Firestore/auth. Future provider stores generic token handles server-side; no sensitive payload. No real pushes.
