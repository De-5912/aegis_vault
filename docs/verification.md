# Verification record · 1.1.0-beta.1

This is an engineering evaluation with synthetic credentials. No user vault was opened. The initial checkout was 0a3f8d7. The GitHub main merge c0c7ed8 had the same tree. Scanning reachable history for obvious credential filenames, private key blocks and common token patterns found no matches requiring rotation. The scan cannot exclude every exposure.

## Automated and rendered checks

Flutter 3.47.7 and Dart 3.13.5 ran on Windows. Dependency resolution including the lockfile check succeeded. The original 20 tests passed despite analyzer findings, a launch-only widget assertion, duplicated filter implementations and a header check that never invoked the parser. The updated suite passed 35 tests with clean analysis.

Real Argon2id and AES-GCM operations and synthetic local files exercise v1 reads, PIN changes, master and emergency access, cancellation, delayed completion, cooldown, profile readback failure, tampering, invalid parameters, missing and damaged files, interrupted promotion, stale erase and queued edits. These tests use a memory secure store and simulated device operation. Legacy fixtures reproduce v1 fields and are not real installations. Failure injection is not a power-cut or disk-full test.

Flutter widget tests rendered phone, small-screen and desktop layouts including 320×568 at 130%, 320×600 at 135%, 390×780, 1100×660 and 1180×720. They cover onboarding, validation, authentication errors, restore, empty search, all four record inspectors, timed masking, login CRUD, favorite toggling, generator, settings, keyboard insets, navigation, a deletion confirmation, inactivity and lock over nested routes. Captures use Windows test fonts. They do not certify native text rendering or screen reader behavior on physical devices.

## Android emulator

A fresh API 37 x86_64 emulator ran a debug test entry point using the actual Android secure store, Keystore, BiometricPrompt and application services with airplane mode enabled. PIN-only creation took 3,156 ms and a new service read a saved synthetic note by PIN in 601 ms in one run. Master unlock, emergency restore and the replacement PIN passed. Those figures include debug overhead and are not ARM64 release timings.

A second run with a device credential exposed a read-only Flutter channel buffer. Cleanup originally raised UnsupportedError after successful OS verification. The corrected implementation clears the native copy and reads the channel view without modifying it. The retest successfully sealed and reopened the device secret with two system prompts, locked and reopened using a third prompt and the independent PIN, then verified master access and recovery with a new PIN. No physical biometric or hardware security-level assertion follows from these results.

To repeat the device-credential test use a disposable emulator with a screen lock and no existing installation. Disable network connectivity and run the following using that emulator's device ID. Do not deploy the smoke entry point to a personal device. It uses temporary storage and the app's real secure storage namespace. Confirm the three system prompts and look for AegisSmoke DONE. Discard the emulator afterward.

```sh
flutter run -d EMULATOR_ID --dart-define=AEGIS_DISPOSABLE_EMULATOR=true -t tool/android_smoke.dart
```

## Search timing

The benchmark compares the original credential search predicate with the production catalog using 10,000 synthetic logins. Each run uses 30 warmups followed by 100 single-match queries. Three local Dart runs gave the following microsecond values.

| Run | Original median | Indexed median | Original p95 | Indexed p95 | Initial index |
|---|---:|---:|---:|---:|---:|
| 1 | 1,156 | 957 | 1,236 | 1,023 | 24,336 |
| 2 | 1,156 | 943 | 1,292 | 988 | 22,875 |
| 3 | 1,194 | 1,957 | 2,354 | 2,324 | 23,499 |

The median of the three medians fell from 1.156 ms to 0.957 ms. One run regressed. The catalog trades memory and construction time for reuse between queries. These measurements exclude widget rendering and storage. Whole-vault writes and synchronous index construction can still cost frames for large vaults. Cold and warm release launch percentiles, peak RAM and sustained device performance remain unmeasured.

## Release boundary

Local Android ARM64 and Windows x64 release builds were exercised. The Android release manifest requests no Internet permission. Without a release keystore the APK is unsigned and fails signature verification as expected. The Windows packaging script includes the complete release directory and Visual C++ runtime files. The Windows runner has no publisher signature. GitHub Actions builds on pull requests, including optional installer compilation when Inno Setup is available. Publication requires the signing configuration described in [release.md](release.md).

Physical upgrade testing, Windows Hello and clipboard integration, clean-machine installation, native file picking, strong biometric enrollment changes, OS-level crash recovery and independent security review remain open.
