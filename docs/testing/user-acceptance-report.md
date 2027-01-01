# User acceptance report - 2027-01-01

Owner: Muhammad Irfan Waseem. Personal UAT has not started. No acceptance claimed.

## Install and inspect the existing verified demonstration

- [Existing demo release](https://github.com/Ir786106/Orient-Plus-Pharmacy/releases/tag/v0.7.0-demo)
- [Android debug APK](https://github.com/Ir786106/Orient-Plus-Pharmacy/releases/download/v0.7.0-demo/OrientPlus-Pharmacy-v0.7.0-debug.apk)
- [Windows portable ZIP](https://github.com/Ir786106/Orient-Plus-Pharmacy/releases/download/v0.7.0-demo/OrientPlus-Pharmacy-Windows-v0.7.0.zip)
- [Checksums](https://github.com/Ir786106/Orient-Plus-Pharmacy/releases/download/v0.7.0-demo/SHA256SUMS.txt)

Android: download the APK from this repository, inspect the source/download, and install only if comfortable with a debug-signed development package. If Android prompts permission to install from your chosen source, enable only for that install and turn it off afterward. Do not disable device protection.
Windows: extract the **entire** ZIP to a folder you own; open orient_plus_app.exe next to its runtime files. Do not run a standalone copied EXE. This is unsigned development software; verify checksum and only proceed if trusted. No installer is supplied.
Web: CI compilation exists; local launch requires a working Flutter SDK. No public connected preview has been deployed.

## Test without programming
1. Open the app and select a synthetic role. No sign-up or genuine credentials needed.
2. Customer: browse/search, add non-Rx demo item to cart, remove quantity; checkout and Rx upload are unavailable.
3. Owner: inspect inventory, procurement, POS, workforce, settings and audit; synthetic changes are not business records.
4. Cashier, Inventory Manager, Procurement Officer, Accountant, HR Manager, Auditor: inspect their restricted modules.
5. Pharmacist, Branch Manager, Customer Support, Delivery Manager, Delivery Rider: verify explicit restricted/unavailable states. No actual clinical or delivery activity.
6. Exit workspace, choose another role, verify a clean demo session. Try light/dark and mobile navigation.
7. Capture failures as screenshot (no private data), version, device, role, steps, expected/actual.

The new checkpoint build, if CI artifact verification succeeds, will be available from Actions with exact source SHA and checksum manifest (not a new published version). Do not interpret installed demo behavior as connected acceptance. Test accounts are not supplied while secure isolated provisioning is pending; never use live pharmacy credentials here.
