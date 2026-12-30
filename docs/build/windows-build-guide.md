# Windows desktop portable development builds
Use an authorized Windows runner with Flutter desktop support, Visual Studio (not merely VS Code), Desktop development with C++ workload, MSVC, CMake and Windows SDK. Check flutter doctor -v. See https://docs.flutter.dev/platform-integration/windows/setup.

In a clean reviewed checkout on Windows with Node 22 and Flutter 3.47.2, run:
    node scripts/native_build.mjs admin windows
Run the customer target in a separate checkout. The script creates only missing Windows native scaffolding from Flutter templates; original Dart code stays unchanged. It resolves dependencies, analyzes, tests, then runs flutter build windows --release --target=lib/main.dart --build-name=0.6.2 --build-number=62. The expected x64 runner output is checked for PE EXE and DLL signatures, Flutter assets and ICU data. The complete runtime tree is copied to dist/windows/ and archived using Windows tar. The archive must contain the actual generated EXE, Flutter DLL and data.

The demo binary uses a release compiler mode but is not production-signed. Extract the complete ZIP to a test folder, run the actual EXE without renaming dependencies, verify startup and resize; do not run the EXE alone from the ZIP viewer. No installer created. Windows build and launch remain unverified.

CI exact SHA-256 checkout passed across nine jobs at commit 0ec71f5d2771023df4acce3d3ea979e67e49e3c541dcd3c1a8e220e8c55a2b4f. Verification run 52748478079: Dart and limited security scan passed; both Flutter dependency resolutions succeeded but analyzer exited 1 on informational-only lints (admin 60, customer material import deprecation). Native admin Android generated scaffold and resolved dependencies, then analyzer stopped on 52 infos. For demo builds, use flutter analyze --no-fatal-infos, preserving reporting and fatal warnings/errors; widget tests and actual package checks remain mandatory. No clean Flutter analysis or artifact claim; informational debt remains to fix.
