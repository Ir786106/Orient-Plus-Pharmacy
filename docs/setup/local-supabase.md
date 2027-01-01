# Disposable local Supabase verification

Do not link the hosted project. These scripts are deliberately limited to the local project `orient-plus-pharmacy-local`, recognized Windows named-pipe Docker endpoint and loopback ports 54321/54322. They reject linked markers and Docker host/context overrides. They do not run reset or db push. CLI status is parsed without printing generated keys. A failed check stops the command. The existing TOML configuration and CLI 2.x compatibility still require runtime verification.

```powershell
./scripts/check_environment.ps1
./scripts/start_local_backend.ps1 -ConfirmDisposableLocal
./scripts/verify_database.ps1 -ConfirmDisposableLocal
./scripts/test_inventory_concurrency.ps1 -ConfirmDisposableLocal
./scripts/run_flutter_checks.ps1
```

Use an unlinked, empty/disposable local checkout and engine. Startup applies migrations and synthetic seed on a fresh stack; never assume a preexisting stack is clean or reset it automatically. Before running database tests confirm the seed has no unrelated records. The concurrency script commits a new unique synthetic organization, branch, item, lot and identities; retains those fixtures so no existing data is deleted. It requires two independent Postgres connections and observes an actual lock wait. It validates exactly one winning reservation, rollback, balance, ledger and idempotency. Additional concurrent POS/transfer/receipt tests remain pending.

Only after verified local tests, use a local publishable key in `SUPABASE_PUBLISHABLE_KEY`, not a secret key. `./scripts/start_connected_admin.ps1` and `./scripts/start_connected_customer.ps1` run the local read-only/scope viewer only; they run pgTAP first, never fall back to mocks. A real synthetic local account must be provisioned before login; no password is seeded. Full auth and clinical upload remain blocked pending implementation and validation.

Reference: https://supabase.com/docs/guides/local-development and https://supabase.com/docs/reference/cli/introduction.
