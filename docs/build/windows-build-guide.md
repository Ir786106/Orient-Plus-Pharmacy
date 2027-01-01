# Unified Windows portable development application — Phase 7

Use an authorized Windows runner with Flutter, Visual Studio's Desktop development with C++ workload, MSVC, CMake, Windows SDK and Node 22. Check flutter doctor -v.

```sh
node scripts/native_build.mjs unified windows
```

The script creates only missing Windows scaffolding, resolves dependencies, analyzes, runs widget tests and builds the original unified app using Flutter release compilation. It validates the PE executable and Flutter DLL, ICU and asset files, preserves the complete runtime tree and verifies ZIP entries. Expected output dist/windows/OrientPlus-Pharmacy-Windows-v0.7.0.zip. It is unsigned development software, not a production installer.

Extract the entire verified package, launch orient_plus_app.exe from its extracted folder and check startup, resizing and role screens. The build and launch checks are distinct. Never run a bare EXE separated from dependencies. No installer until an authorized installer toolchain and actual validation exist.