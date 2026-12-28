# Aegis Vault

Aegis Vault is a local Flutter app for one person's passwords, bank and NetBanking details, payment cards and secure notes. It has no account, analytics, sync, network updater or recovery service. This branch targets Android ARM64 and Windows x64. Linux remains experimental.

**Evaluation build 1.1.0-beta.1. Use synthetic data.** Device authentication, upgrades and disaster recovery need physical-device checks and an independent review. There is no stable release from this branch.

## Using the vault

- Create a vault with a unique master passphrase and a separate 6–12 digit PIN. Choose device verification if available. On Android the two setup prompts protect the device secret and then verify it. The independent master and emergency methods remain available.
- Reveal and record the one-time emergency key somewhere separate from backups. The app cannot display it again. Losing both portable recovery secrets can make a backup permanently inaccessible.
- Search by title, username, site, bank, branch, final digits or ordinary note text. Passwords and protected note bodies are excluded. Choose a collection to filter by category or network. Star frequent items. Reused passwords identifies exact password matches among logins.
- In Windows use Ctrl+F to focus search, Ctrl+N for a new item and Ctrl+L to lock. Locking discards unsaved edits. On phones use the category strip and bottom navigation.
- In Settings choose **Export encrypted backup**, then choose a local folder or removable storage. A system picker can also offer third-party providers. Avoid those for offline storage. Test your recovery secret on a separate test profile before relying on a backup.

## Restore and update

Select **Restore from backup** at setup or **Restore backup** in Settings. Pick the file, choose master passphrase or emergency key explicitly and set new local access. After returning from an Android file picker you may have to unlock and select **Continue restore**. Restore replaces records rather than merging them. The emergency key and master passphrase belong to the backup. Restore does not generate a replacement emergency key.

Try **Recover previous version** on the lock screen for a damaged document. This requires the secret for that version. If the active file cannot be parsed or an authenticated key cannot open its payload, the lock screen also offers an encrypted backup restore. Recovery retains the existing primary separately when possible. Old copies can include deleted records. Protect them like backups.

Existing v1 PINs still work. After verifying an external backup, open **Settings → PIN and device verification** and verify the current PIN, master passphrase or emergency key to switch to the new local profile. This also resets forgotten PINs. An older application may require portable recovery after a profile change. Do not downgrade over an active vault.

## Install a verified beta

Obtain published builds only from [GitHub Releases](https://github.com/De-5912/aegis_vault/releases). Compare the SHA-256 digest with SHA256SUMS.txt before installation. For example, run the following from PowerShell in the download directory.

```powershell
Get-FileHash -Algorithm SHA256 .\AegisVault-v1.1.0-beta.1-windows-x64.zip
```

**Windows 10/11 x64** — Extract the whole ZIP into a new directory and run aegis_vault.exe. Keep the data directory and DLLs with it. A setup EXE may also be provided. Windows may report an unknown publisher because the app has no Authenticode signature. Verify the source before running. Close the old program and back up before changing versions. The program is portable, while local vault access stays with your Windows profile.

**Android ARM64** — Use only a signed APK with a verified publisher fingerprint. Open it from local storage and approve the installation only if you trust the source. A debug-signed installation cannot normally be upgraded with a different signing key. Keep that installation intact, export an encrypted backup and verify restore on another device or test profile first. Never uninstall to resolve a signature conflict without a verified recovery path. Unsigned build outputs cannot be installed.

## Develop

Use Flutter 3.47.7 with Dart 3.13.5, Android SDK 36 and a Windows Visual Studio C++ desktop workload. Commands run from the repository root.

```sh
flutter pub get --enforce-lockfile
flutter analyze
flutter test
dart tool/benchmark.dart
flutter build apk --release --target-platform android-arm64
flutter build windows --release
```

Run `./tool/package-windows.ps1` in PowerShell on Windows. It checks the release directory and bundles the Flutter engine, assets, plugins and Visual C++ runtime. If Inno Setup 6 is installed in the default x86 Program Files path it also compiles the per-user installer. Rebuild launcher icons with `flutter test tool/icons.dart`. On Windows, `flutter test --dart-define=CAPTURE=true test/widget_test.dart` writes synthetic renders under build/screens.

Read the [product brief](docs/product.md), [security and recovery notes](docs/security.md) and [release procedure](docs/release.md) before testing or distributing.
