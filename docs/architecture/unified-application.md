# Unified application (ADR-017)

The official installable application is apps/orient_plus_app (0.7.0+70). Its sole main.dart selects explicit mock/local/remote mode; native builds use default mock. The legacy admin/customer packages are retained as feature libraries and regression targets, not distribution targets. One GoRouter per active demonstration workspace reuses existing page classes and shared OrientShell. A new ProviderScope is created per selection; exiting discards in-memory data. No demo role selection exists in connected mode.

Connected mode uses Supabase Auth and WorkspaceRepository. Staff navigation is deny-by-default; no operational mutations or clinical approval enabled. Legacy branch data remains synthetic BR-MAIN only; additional scope-aware connected modules are pending.
