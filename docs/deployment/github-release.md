# Unified development release

Native CI uses the exact event SHA and only the default synthetic demo entrypoint; checks APK identity/version/debug signature, Windows PE/runtime files and SHA-256 manifest. Only the unified app is distributed. Routine builds do not publish releases. Intentional new owner tags may trigger the separate verified prerelease workflow described below. No production signing, store deployment or live database changes. Do not publish a release with missing binaries or fabricated screenshots. Device installation and Windows startup are separate acceptance gates.

Published and verified on 2026-12-30: https://github.com/Ir786106/Orient-Plus-Pharmacy/releases/tag/v0.7.0-demo (prerelease true, five uploaded assets). Exact source 0aa1369030eeee57f838a0261546431f69510254f41525c9a9d5cdd204a3dd14. APK 159130268 bytes; Windows ZIP 12210651 bytes. SHA256SUMS.txt and BUILD_MANIFEST.json included. CI runs 52753156829 and 52753156873 passed. Do not overwrite this release.


## Phase 8A.3 — controlled release automation
The previous automatic publish job attempted to recreate v0.7.0-demo on a routine development push. Native run 52994968136 jobs Android, Windows and verify succeeded; only publication job 164089094606 failed with “Release already exists; refusing to overwrite assets”. Existing release stays intact. Normal native CI now builds/uploads only and does not grant contents:write.

### How to download development artifacts
1. Open https://github.com/Ir786106/Orient-Plus-Pharmacy/actions/workflows/application-builds.yml and select a successful run for the desired commit.
2. Download the two platform artifacts and verified-manifest artifact from the run's Artifacts section. Names carry actual app version, full source SHA and attempt number; artifacts are retained for 14 days. APK debug/test signed; Windows portable package unsigned. Verify SHA256SUMS.txt against the two binaries. No device launch is implied.

### Owner-only intentional release checklist (not executed in this repair)
- [ ] Explicitly authorize a new demo/beta release; ensure protected tag rules and development-release environment reviewer restrictions are configured by repository owner where supported. The code additionally restricts actor, triggering actor and tag sender to Ir786106. Do not create a tag merely to test.
- [ ] Set the true version+build in apps/orient_plus_app/pubspec.yaml; commit reviewed source, successfully run all seven verification and all three native jobs on development/phase-6 for that exact SHA. For example, actual 0.8.0+80 supports v0.8.0-demo or v0.8.0-beta.1. Stable release is intentionally blocked while synthetic. Do not relabel earlier binaries.
- [ ] Confirm exact commit and available unexpired attempt-specific artifacts; if expired or partial rerun produced mismatched attempt names, perform full exact-source native rerun or new verified source commit. Never mix runs/commits.
- [ ] Owner creates and pushes an unused lightweight tag pointing to that exact verified commit (no tag force update). This is the intentional trigger, not a normal development push. Tag must match actual version. The new workflow exists on development source; manual dispatch of a new workflow requires default-branch registration and is not used here. No PR event triggers publishing.
- [ ] Release workflow resolves tag (including supported annotated object chain), selects successful push workflow runs, checks required jobs, downloads exact run and attempt artifacts, rehashes all files and compares combined manifest/checksums. Existing release lookup accepts only 404 as absent; API errors fail. Same exact tag and all identical assets is a no-op; conflicting, incomplete, draft or mismatched release must not be overwritten. Failed concurrent creation fails closed; per-tag workflow concurrency serializes authorized runs. Only new prerelease creation uses write permission.
- [ ] Verify actual release page, assets, sizes and source; publish links in README only after verification. No production deployment, signing or clinical approval.

### Historical failure evidence
- 52584542123 / 162709882366: checkout action failed before checks; 64-character identifier treated as ref by old checkout implementation. 52747908796 / 163257210075: explicit client SHA-1/server SHA-256 mismatch, exit 128. Matching object-format initialization fixed this.
- 52748478079 / 163259146280 and 52748478128 / 163259146207: informational Flutter lints caused analyzer exit; existing nonfatal-info option preserved (warnings/errors fatal).
- 52749277016 / 163261836988 and native 163261836497: widget finder duplicate Purchase orders and off-screen POS control; corrected tests now pass. 163261837086 and 163264297940: connected web nullable equality Map type compile error, corrected in previous checkpoint.
- 52749825631 / 163265348623 and 52749825707 / 163268082859: dependent job fetched advanced ref, exact SHA mismatch; now try exact SHA first and explicitly refuse different source if fallback ref advanced. No TLS disabling. Native #7 release collision is separate. Historical failures retained; no failed old run replay or fabricated success.
- Action runtime upgrade: setup-node v6, setup-java v5, upload-artifact v6 and download-artifact v7; Flutter 3.47.2 / Node 22 / Java 17 remain explicit. Other compatible action versions retained. Current CI must verify actual behavior.

### Main synchronization and installation
- For the 0.7.1 demo candidate, merge the exact reviewed development checkpoint after all required checks, preserving history and branch protection. The release script now rejects any tag whose exact verified source is not in main history. The owner must create the new unused version-matching tag after that merge. Published assets include an installation guide. Verify checksums before extracting a complete Windows runtime; no installer or signing claims unless actually verified.
