# GitHub workflow

Official public repository: https://github.com/Ir786106/Orient-Plus-Pharmacy. Default branch main. Use routine user-authorized, reviewed normal commits/pushes; partial/unverified work belongs on `development/phase-6` or clearly labeled successor branch, with draft PR. Never push keys, personal records, confidential source documents, private model data or generated artifacts. Run tests and update repository tracking docs for each meaningful checkpoint. Verify remote head, file contents, commit link and CI status. Main is protected by the project acceptance process, regardless of repository branch settings.

Local Git presently has no commits, index writes were previously denied, and `git ls-remote` failed with getaddrinfo thread error. Do not force-push the unrelated local history. Use a normal authorized clean checkout of remote history when available. Authorized GitHub connector can create reviewed Git tree/commit on verified remote parent and update a development ref without force. Preserve unrelated remote paths; compare remote and local contents before publication. Do not bypass denied tool actions. Local working tree remains unsynchronized with remote metadata. 

Phase 5B snapshot: 104 reviewed text files; 55 previous remote paths compared byte-for-byte (44 identical, 11 revised, 49 new, none deleted). No common credential-pattern matches in limited scan. Published after fresh user confirmation on development/phase-6, commit d00857bb4804c45a6b546e831bcb490f902dd6f83a43612f2aa3ba9ed8457ae5; migration readback matched. Main unchanged at 9ab3f8ce72df2052464fcb46cd4606ed123f885729d0ce11aafe838fbe7c22e6. No CI run returned for Phase 5B snapshot push.


## Phase 8A.3 responsibilities
- Local development verification: branch pushes/PRs and supported manual dispatch; exact immutable SHA fetch first, event-ref fallback only on identical commit; seven jobs incl. Dart, Flutter, disposable database and concurrent transaction tests. Release-policy fixtures run with domain checks.
- Native builds: relevant development pushes/manual runs; read-only contents; version from unified app pubspec; Android debug APK and Windows portable ZIP; exact-source per-platform manifests and aggregate checksums. No privileged publishing on normal pushes.
- Intentional release: newly created owner demo/beta tag after successful exact-source development/native push runs. Separate write-permission job, per-tag concurrency, tag lookup, idempotent comparison, no overwrite. See release guide. No production deployment.
- PR #1 remains draft; duplicate #2 closed unmerged, checkpoint branch/history/reviews preserved. CodeRabbit auto review skipped on draft/low-star repository; no paid services or claims of review approval.
