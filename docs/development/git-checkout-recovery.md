# Phase 6B Git checkout investigation
Date: 2026-12-29.

- Local origin matches Ir786106/Orient-Plus-Pharmacy.git. Local main is unborn, no revision at HEAD. git ls-remote --heads origin development/phase-6 fails with getaddrinfo() thread failed to start. No local fetch, staging or ref change.
- Connector reports development checkpoint 9ea72b478fe09b2f60ff6c341f6c45853cb54221db7d54f3e28d69f1eca27598 and documentation checkpoint 82d0073c6113b189fe8503cdd96cee25a3fede5cedd5ea914e6524d817796b76. The latter's commit diff and status file are readable.
- Runs 52581861990 and 52582369131 each failed at checkout in all five runnable jobs; transactional skipped. Second-run database log shows git fetch of exact event SHA 82d0073c6113b189fe8503cdd96cee25a3fede5cedd5ea914e6524d817796b76 into refs/remotes/origin/development/phase-6, three attempts, couldn't find remote ref, exit 128. No code execution in either run.
- Connector object readback does not establish that Git transport serves those objects. Root cause of discrepancy unconfirmed. Do not substitute main, a moving branch or unrelated source. Do not rerun unchanged failed runs.
- Workflow now explicitly uses github.sha, verifies git rev-parse HEAD on all five job definitions before running any tests; PR event tests the corresponding merge revision. This is a verification guard, NOT a checkout repair.
- Next: use normal authorized Git client/sane network, confirm remote ref and exact object; reconcile preserving history. If runner cannot fetch it, report transport issue, don't claim runtime success. No permissions changed.