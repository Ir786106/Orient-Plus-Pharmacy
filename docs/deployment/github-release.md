# Unified development release

Native CI uses the exact event SHA and only the default synthetic demo entrypoint; checks APK identity/version/debug signature, Windows PE/runtime files and SHA-256 manifest. Only the unified app is distributed. If verified, publish a development prerelease tagged v0.7.0-demo with the real APK, Windows portable ZIP, SHA256SUMS.txt and manifest. No production signing, store deployment or live database changes. Do not publish a release with missing binaries or fabricated screenshots. Device installation and Windows startup are separate acceptance gates.

Published and verified on 2026-12-30: https://github.com/Ir786106/Orient-Plus-Pharmacy/releases/tag/v0.7.0-demo (prerelease true, five uploaded assets). Exact source 0aa1369030eeee57f838a0261546431f69510254f41525c9a9d5cdd204a3dd14. APK 159130268 bytes; Windows ZIP 12210651 bytes. SHA256SUMS.txt and BUILD_MANIFEST.json included. CI runs 52753156829 and 52753156873 passed. Do not overwrite this release.
