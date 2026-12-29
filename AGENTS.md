# Orient Plus Pharmacy contributor instructions

Read PROJECT_STATUS.md before continuing. Preserve existing work and the Git remote.
Use the 19 Medora v2.0 planning documents (MED-02 through MED-20) plus the Orient Plus master specification; the official name is Orient Plus Pharmacy, with OrientRx-LM as the scratch model.
Build phased, tested Flutter apps; share models and design tokens. Use Supabase Auth and PostgreSQL for authoritative operations and Firebase for notifications, supported diagnostics and privacy-approved analytics. Do not duplicate identity.
Use only synthetic development data. Keep AI worker draft-only; never automate pharmacist approval, dose inference, medicine substitution or dispensing. Enforce authorization and transactional inventory server-side. Do not expose service keys, push to remote, run destructive migrations or release to production without authorization.
Record actual tests/results, blockers, decisions and next steps in PROJECT_STATUS.md and CHANGELOG.md.

Phase 5: never apply generated SQL to hosted Supabase or push GitHub without fresh approval. Default main.dart remains mock; connected_main.dart must opt in, no demo fallback. Execute clean local migrations and distinct-identity negative RLS/concurrency checks before connecting real workflows.

Phase 5B: use the local-only scripts and keep migration history immutable. Run regression, SQL lint/pgTAP, distinct-identity RLS and actual multi-connection tests on a confirmed disposable local stack before enabling business workflows. Do not treat static checks as runtime security. Never use hosted Supabase configuration in local tests or print keys. Flutter analysis/build and real Auth remain mandatory acceptance gates.
