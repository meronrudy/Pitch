# Privacy Architecture

Pitcher Passport starts parent-managed and explicitly supports under-13 athletes.

## First Slice

- Sign in with Apple identifies the parent account.
- Date of birth determines whether parental consent must be captured.
- The backend records consent and audit events.
- Per-athlete envelope encryption metadata is created at athlete creation time.
- Development stubs stand in for production KMS and object storage.
- No advertising or third-party analytics are included.

## Data Boundaries

- Workload, videos, mechanics, warnings, and audit history are app-owned records.
- Apple health-data APIs are intentionally absent from the first implementation.
- Object storage holds raw video assets.
- PostgreSQL holds metadata, observations, sessions, events, roles, consent, and audit trails.

## Later Production Work

- Replace `StubVaultCryptoService` with cloud KMS envelope encryption.
- Replace `StubObjectStorageSigner` with real S3-compatible presigned uploads.
- Add retention policies by record type.
- Add full access grant/revocation flows before institutional sharing.
