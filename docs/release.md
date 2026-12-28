# Beta distribution

The workflow in .github/workflows/vault.yml checks pull requests to main, main pushes and beta tags. It builds with the lockfile on Linux and Windows and uploads Windows packages and an unsigned Android intermediate. No signing credentials are passed to pull request builds. The app itself never checks for updates.

## Signing prerequisites

Configure a protected GitHub environment named `prerelease` with trusted tag restrictions and reviewers. Use the existing persistent Android publisher identity. Store its base64-encoded keystore and passwords in GitHub environment secrets, never in the repository, command history or a pull request.

| Name | Value |
|---|---|
| AEGIS_KEYSTORE_BASE64 | Base64 of the protected Android release keystore |
| AEGIS_KEY_ALIAS | Signing alias |
| AEGIS_STORE_PASSWORD | Keystore password |
| AEGIS_KEY_PASSWORD | Key password |
| AEGIS_CERT_SHA256 | Environment variable containing the trusted signing certificate digest, lowercase hex without separators |

Keep a separate secure backup of the signing identity. If there has never been a production certificate, the publisher must establish and retain one before distributing the first signed APK. For a local signed build, supply AEGIS_KEYSTORE as an absolute path and the same three alias and password environment variables. With no store configured the local release APK is unsigned. Never substitute the debug key.

## Publication and acceptance

1. Review changes, inspect CI and test recovery on synthetic copies. Confirm the distribution certificate and a higher Android version code. Check install, update, cancellation, interrupted writes, disk-full behavior, device enrollment changes, session lock, clipboard replacement and airplane mode on supported devices. Run the extracted ZIP and installer on clean Windows profiles.
2. Tag only a reviewed commit with the beta version from pubspec.yaml excluding its build number, such as v1.1.0-beta.1. A matching tag starts the environment-gated publication job after both builds succeed. The job aligns the APK, signs it with apksigner, validates the certificate digest and signature, creates SHA256SUMS.txt and publishes generated notes as a GitHub prerelease. Missing secrets or a wrong fingerprint stop publication.
3. Verify downloaded assets and checksums after publishing. The Windows package is unsigned unless a publisher signs it separately. The optional installer depends on Inno Setup 6. The automation does not publish stable releases. Require complete physical-device verification and closure of critical security or data-loss findings before a stable release.
