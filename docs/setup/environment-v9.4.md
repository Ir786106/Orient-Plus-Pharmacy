# V9.4 managed Windows environment recovery checkpoint

This repository cannot grant administrator permissions or defeat managed execution restrictions. The agent runs against the existing Windows workspace, not a clean independent machine, but the managed execution identity is non-admin. Do not infer that the owner's normal interactive Windows session has the same restrictions.

## Actual observations (2027-01-02)

- Windows NT 10.0.19045, 64-bit, non-administrator. Reported C: free 14,948,311,040 bytes; D: free 20,276,125,696 bytes. CPU virtualization and memory CIM query did not return usable results. No BIOS or feature-state conclusion.
- WSL executable present; status/list access denied. Version flag unsupported in this installation. No distribution or Linux runtime verification. No update, uninstall, conversion or reset.
- Docker client 29.10.2 and Compose 5.8.1 returned version text, but user Docker config access denied and docker_engine pipe absent. No engine or test container. No factory reset, prune, or Docker licensing changes.
- Flutter location exists, cache lockfile read-write open denied. Existing standalone Dart 3.13.2 works; Node 26.5.0, npm 11.17.0, Java 21.0.13.0.3 and Git 2.54.0.windows.1 return versions. Android SDK environment path exists, ADB and native local builds not verified. Visual Studio availability not established.
- Supabase CLI not located locally; npm official registry metadata request failed EACCES (also log directory denied). No npm install attempted, no package/lockfile changed. Existing unlinked local config verified. No stack, migration, Studio, or local live Auth.
- Firebase CLI present, version fails with EPERM opening existing user credential config; FlutterFire executable file present, runtime not verified. V9.2 offline client config preserved, no regeneration/registration or secret exposure.
- Python executable is WindowsApps alias, execution denied. No project venv, AI dependencies, model training or services. Existing AI/ML directories preserved.
- Git origin matches existing remote; local HEAD absent, no staged commit or checkout reconciliation.

## Automated entry point

From normal owner PowerShell in the repository root:

    ./scripts/setup_environment.ps1

Runs a bounded read-only preflight without raw command output. An exit code of 1 means local backend prerequisites are not verified, not that the script crashed. Diagnostic alone does not install software. Run with `-RunRegression` to execute independent tests even if prerequisites are blocked. Only after verifying the intended disposable project use `-ConfirmDisposableLocal` to opt into the existing local stack startup and explicit nested pgTAP suite. The script does not reset data or enable connected UI, hosted authentication or business writes. Actual concurrency/real Auth/MFA acceptance remains separate. `run_flutter_checks.ps1` now includes unified app plus legacy apps and only builds separate connected entrypoints if they exist.

## Owner-only recovery actions

Open a normal authenticated Windows PowerShell outside the restricted managed execution context; do not broadly change ACLs or disable protections. Check `wsl --status`, `wsl --list --verbose`. If Windows feature, WSL kernel/update or restart is actually required, review Microsoft guidance and approve specific administrator action; do not unregister distributions. Start existing Docker Desktop normally and check `docker info`, then if engine confirmed local run `docker run --rm hello-world`. Verify disk use, license eligibility and correct WSL integration before changing anything. If Docker still fails, provide nonsecret diagnostic error only.

After registry access and Node compatibility verified, install official project-local Supabase CLI with explicit compatible version and review resulting package/lockfile; do not use unsupported global npm installation. Re-run the setup preflight, and use disposable local confirmation only after checking no valuable local data. Firebase CLI owner session and FlutterFire CLI reconciliation are separate; do not share credential-store contents. Flutter cache issue must be resolved by ordinary supported owner access to the existing or approved user-writable SDK; never bypass file permissions.

References: https://learn.microsoft.com/windows/wsl/troubleshooting ; https://docs.docker.com/desktop/setup/install/windows-install/ ; https://supabase.com/docs/guides/local-development .

No paid service, hosted Supabase migration, Firebase provider, live Hosting, production release or system installation was performed in this checkpoint.
