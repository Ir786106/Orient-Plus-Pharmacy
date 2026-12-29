# Orient Plus Pharmacy contributor instructions

Read PROJECT_STATUS.md before continuing. Preserve existing work and the Git remote.
Use the 19 Medora v2.0 planning documents (MED-02 through MED-20) plus the Orient Plus master specification; the official name is Orient Plus Pharmacy, with OrientRx-LM as the scratch model.
Build phased, tested Flutter apps; share models and design tokens. Use Supabase Auth and PostgreSQL for authoritative operations and Firebase for notifications, supported diagnostics and privacy-approved analytics. Do not duplicate identity.
Use only synthetic development data. Keep AI worker draft-only; never automate pharmacist approval, dose inference, medicine substitution or dispensing. Enforce authorization and transactional inventory server-side. Do not expose service keys, push to remote, run destructive migrations or release to production without authorization.
Record actual tests/results, blockers, decisions and next steps in PROJECT_STATUS.md and CHANGELOG.md.
