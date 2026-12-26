# Windows desktop support

NoorZekr includes the upstream Flutter Windows desktop runner and a per-machine Inno Setup installer.

## Current supported target

- Windows 10 (x64) and Windows 11 (x64).
- Installer: `NoorZekr-Setup-x64.exe`.
- The installer bundles the Flutter release output and installs the Microsoft Visual C++ x64 runtime.
- Build, Dart analysis, Flutter tests, desktop packaging, silent installation, application launch and uninstall smoke tests run in `.github/workflows/windows-desktop.yml`.
- A manual run uploads the installer as a 30-day Actions artifact. A `v*` tag also publishes it to GitHub Releases.

## Explicit compatibility limits

This is not advertised as supporting Windows 7, Windows 8.1, or 32-bit Windows.

The pinned IQRA application requires Dart SDK `^3.13.5` and uses the current Flutter Windows desktop engine. Flutter's supported Windows desktop target is x64 (and ARM64 on supported toolchains), not x86. The current Windows runner manifest also declares Windows 10/11. An installer cannot make an unsupported Flutter engine or architecture compatible with older operating systems.

Do not label an x64 package as 32-bit, and do not claim Windows 7/8.1 support without a separate legacy runtime/engine port and real clean-machine tests. That work is a distinct compatibility project, not an installer setting.

## Build locally

From `vendor/IQRA/iqra_app` on a Windows machine with Visual Studio 2022 C++ desktop tools:

```powershell
flutter config --enable-windows-desktop
flutter pub get
flutter analyze --no-pub --no-fatal-infos
flutter test --no-pub
flutter build windows --release
```

The distributable bundle is in `build/windows/x64/runner/Release`. Compile `installer/windows/NoorZekr.iss` with Inno Setup 6 to create the installer.
