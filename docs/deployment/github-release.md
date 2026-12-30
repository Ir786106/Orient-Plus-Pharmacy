# Unified development release

Native CI uses the exact event SHA and only the default synthetic demo entrypoint; checks APK identity/version/debug signature, Windows PE/runtime files and SHA-256 manifest. Only the unified app is distributed. If verified, publish a development prerelease tagged v0.7.0-demo with the real APK, Windows portable ZIP, SHA256SUMS.txt and manifest. No production signing, store deployment or live database changes. Do not publish a release with missing binaries or fabricated screenshots. Device installation and Windows startup are separate acceptance gates.
