# Aegis Vault

Aegis Vault is an offline-first, highly secure cross-platform encrypted password and financial information manager. It is designed to prioritize data confidentiality, cryptographic integrity, and secure local authentication over cloud convenience.

## Features

- **Passwords & Credentials**: Organize your logins by explicit strict categories (Websites, Apps, Banking, Social). Passwords are automatically masked and feature auto-clearing clipboard interactions.
- **Financial Vault**: Store and view virtual representations of credit/debit cards, and organize complex NetBanking credentials securely.
- **Secure Notes**: Encrypt confidential textual information.
- **Zero-Knowledge Architecture**: The vault payload is exclusively encrypted using `AES-256-GCM` with keys derived via `Argon2id`.
- **Encrypted Local Backups**: Export `.aegis` envelope files that can be securely moved between devices using a cryptographically derived Recovery Key.

## Security Design

Aegis Vault uses a strict security architecture. There is no cloud backend, no telemetry, and no account synchronization. Your data never leaves your device unless you manually export an encrypted backup.

- **Vault Encryption**: Symmetric `AES-256-GCM` encryption leveraging a randomly generated 256-bit Vault Encryption Key (VEK).
- **Key Derivation**: All passwords and PINs pass through `Argon2id` (64 MB, 3 Iterations, 1 Parallelism) combining unique per-vault salts to mitigate offline brute-forcing capabilities.
- **Multifactor Authentication (MFA)**:
  - When enabled, unlocking the vault requires **2-Stage MFA**: Device Biometrics (Stage 1) followed by the Aegis PIN (Stage 2). 
  - *Cryptographic Enforcement*: Stage 1 is not a simple UI bypass. It extracts a high-entropy `biometric_local_secret` from the OS Keystore, which is then concatenated with your Stage 2 PIN to unwrap the root VEK. This effectively binds the local decryption to physical device presence and biometric acceptance.
- **Offline PIN-Bypass Prevention**: Legacy PIN-only key wraps are actively destroyed when biometrics are enabled, protecting the `.aegis` payload from local offline PIN extraction/guessing.
- **Emergency Recovery**: Devices can be lost. `Aegis Vault` generates a 64-character Emergency Recovery Key upon vault creation, allowing you to restore your vault onto a new operating system from a manual backup file.

*Disclaimer: Aegis Vault has not undergone an independent professional security audit. Users should evaluate the repository source and local deployment environments before trusting it with critical assets.*

## Supported Platforms

- **Android**: Verified. Full fingerprint and facial biometric integration via Android Keystore.
- **Windows**: Verified. Windows Hello integration. (Requires VS2022 / C++ desktop workload to compile).
- **Linux**: Experimental. Relies on `fprintd` for biometrics and `secret-tool` for local keyring support.

## Development Setup

### Prerequisites
- Flutter SDK (v3.13+)
- Dart SDK (v3.1+)

### Build Instructions

**Android:**
```bash
flutter pub get
flutter build apk --release
```

**Windows:**
```powershell
flutter pub get
flutter build windows
```

### Testing

To execute the internal cryptographic and integration test suites:
```bash
flutter test
```

## Repository Structure

The Aegis Vault Git history adheres to the **Rainbow Hydra** methodology: distinct feature branches originate from integrated generation baselines, providing an organized view of historical parallel development across Core Architecture, Cryptography, Layouts, and Testing. 

**Note**: All actual user vault records, environment properties, and Keystore signing artifacts are strictly blocked via `.gitignore`.
