# Flutter SDK troubleshooting

2026-12-29: the existing `C:/flutter/sdk/flutter/bin/cache/lockfile` is present with length zero. A non-modifying read/write open fails with access denied; no visible Dart/Flutter process was present at inspection. This proves unavailable write access in this execution context, not a diagnosis of antivirus or a stale lock. The direct Flutter version attempt did not complete and was stopped. Previous Flutter commands failed before compilation. No authorized alternate installed SDK was found in the checked locations.

Do not delete the lockfile or alter broad ACLs. Use a normal authorized user-writable SDK install and set `FLUTTER_ROOT` in the developer shell. If even ordinary authorized Windows execution fails, have the system administrator review the precise SDK ownership/ACL and restrictive execution environment. Install from official Flutter distribution only. Do not copy restricted cache data or redirect around filesystem controls.

Dart command `analyze` initially printed no code issues but exited 1 from an analytics log deletion denied in the user's AppData. The supported command-local `--suppress-analytics` option (confirmed by `dart --help`) allowed the same analyzer to exit 0 without changing analytics configuration. It does not repair Flutter/cache or enable package resolution.
