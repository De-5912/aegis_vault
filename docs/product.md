# Aegis Vault · scope and design brief

Starting revision 0a3f8d7 includes the hardening branch above main. Preserve that work. The target is one person and one local vault per OS profile. No accounts, remote checks, transfers of money or background services. An update must preserve application IDs, Windows product metadata used for paths, signing identity and the serialized v1 format.

## What ships today

Flutter's Provider exposes a single AuthService. A home switch chooses onboarding, lock or dashboard. Secondary screens push routes above that switch. Four immutable record types live in mutable arrays in one JSON document. Credential IDs can be referenced by banks. Categories, card networks, favorite flags, note protection metadata and edits must survive round trips. Saving replaces a whole encrypted snapshot. PIN and optional device secret wrap the same random vault key as the portable master and emergency routes. Only the latter two travel with a backup.

Current failure paths include orphaned routes on lock, an inactive timeout after unlock, a mobile More → Notes loop, ignored note filters, unmasked fields, lost metadata during edits and guessing the recovery method from hyphens. The recovery screen reports existence only. A bad restore or interrupted settings change can lose local access. Startup misses a lone backup. Previous writes are deleted. The ordinary device prompt and storage reads are separate. The Android release configuration uses debug signing. Tests often exercise copied predicates instead of production services.

## Decisions before implementation

1. Keep AES-GCM and Argon2id parameters and v1 portability. Isolate derivation. Bind optional Android access to Keystore operations, preserve Hello with an accurate assurance label and keep independent PIN and explicit recovery methods. Stage local credentials under unique references and read back and verify before activation. Invalidate in-flight authentication and replace the whole navigator on lock.
2. Authenticate and parse imports before any replacement. Serialize changes against the latest snapshot. Retain a previous encrypted generation, limit input, flush and verify temporary files. Require explicit selection for rollback. Never test with a live vault.
3. Use a searchable index as home, with an ink navigation surface, warm paper canvas, pine actions and brass favorite marks. Use direct phone navigation and a persistent desktop inspector. Prefer readable type, restrained dividers, visible keyboard focus and one deliberate action per reveal or copy. Reuse model-driven forms and preserve unfamiliar categories.
4. Measure a repeatable local search workload, exercise real storage and rendered screens on synthetic fixtures, build both targets and gate prereleases on signing and checks. Treat device, upgrade and independent security verification as distinct from compilation.
