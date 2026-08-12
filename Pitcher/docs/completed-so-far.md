# Completed So Far

Last reviewed: August 12, 2026

This ledger records implementation that exists in the repository today. It is intentionally evidence-based so roadmap status can be updated without rereading every source file.

## Repository Shape

Status: [x] Done

- [x] `Pitcher/` exists as a standalone product tree.
- [x] `Pitcher/apple` contains the native Apple code.
- [x] `Pitcher/backend` contains the Vapor vault.
- [x] `Pitcher/schemas` contains the portable archive schema.
- [x] `Pitcher/models` contains product/domain model notes.
- [x] `Pitcher/docs` contains implementation, privacy, Watch hardware-spike, and roadmap documentation.

Evidence:

- `Pitcher/README.md`
- `Pitcher/apple/Package.swift`
- `Pitcher/backend/Package.swift`
- `Pitcher/schemas/pitcher_archive.schema.json`
- `Pitcher/models/README.md`

## Apple Rename and Runtime Separation

Status: [x] Done

- [x] Pitcher Apple modules and products are named `PitcherShared`, `PitcheriPhone`, `PitcherWatch`, `PitcherMac`, and `PitcherValidation`.
- [x] Pitcher resource and entitlement files use Pitcher names.
- [x] Legacy physiology readiness, timer-state, Rust linkage, and Rust FFI references are absent from `Pitcher/`.
- [x] The Mac target remains as a minimal read-only Passport shell.

Evidence:

- `Pitcher/apple/Package.swift`
- `Pitcher/apple/project.yml`
- `Pitcher/apple/Sources/PitcherShared`
- `Pitcher/apple/Sources/PitcheriPhoneApp`
- `Pitcher/apple/Sources/PitcherWatchApp`
- `Pitcher/apple/Sources/PitcherMacApp`

Verification:

```sh
# Search Pitcher source, schemas, and model docs for excluded legacy runtime markers.
```

Current result: no matches in runtime source, tests, schemas, or domain-model files. Roadmap docs intentionally name legacy terms while tracking removal.

## Shared Domain Model

Status: [x] Done

- [x] Shared models exist for guardian accounts, athlete profiles, access roles, team context, seasons, throwing sessions, throwing events, pitch markers, rest policies, rest requirements, videos, mechanical observations, warnings, sync records, audit events, and passport manifests.
- [x] Athlete-scoped records preserve IDs, athlete IDs, timestamps, source, device, schema version, and optional provenance.
- [x] Throwing categories remain explicit: `gamePitch`, `bullpenPitch`, `warmupThrow`, `longToss`, `lessonThrow`, and `otherThrow`.
- [x] The ledger summary keeps official game pitches separate from total recorded throwing.
- [x] The archive manifest reserves athlete, season, session, workload, mechanics, warning, video, and provenance sections.

Evidence:

- `Pitcher/apple/Sources/PitcherShared/Models.swift`
- `Pitcher/apple/Sources/PitcherShared/PitcherPolicies.swift`
- `Pitcher/schemas/pitcher_archive.schema.json`
- `Pitcher/models/README.md`

## iPhone First Slice

Status: [~] In progress

- [x] Local SwiftData mirrors exist for athlete, session, event, video, and mechanical observation records.
- [x] Parent-managed athlete creation is implemented locally.
- [x] Throwing session entry is implemented locally.
- [x] Ledger screen shows separated throwing totals.
- [x] Rest card calculates Little League status from game pitches.
- [x] Video capture/attach flow creates local video metadata.
- [x] On-device Vision observations are stored locally as mechanical observations.
- [x] Vault settings, parent-auth stub, sync, and Watch pairing-code generation exist.
- [~] Real Sign in with Apple is not implemented.
- [~] Sync pull/reconciliation is not implemented.
- [~] Real video-byte upload to object storage is not implemented.

Evidence:

- `Pitcher/apple/Sources/PitcheriPhoneApp/RootView.swift`
- `Pitcher/apple/Sources/PitcheriPhoneApp/PitcherAppModel.swift`
- `Pitcher/apple/Sources/PitcheriPhoneApp/LocalPitcherModels.swift`
- `Pitcher/apple/Sources/PitcheriPhoneApp/PitcherVisionAnalyzer.swift`
- `Pitcher/apple/Sources/PitcheriPhoneApp/VideoRecorder.swift`

## Watch First Slice

Status: [~] In progress

- [x] Watch app can start and end a pitching session.
- [x] Watch app records manual pitch markers.
- [x] Watch app tracks elapsed time.
- [x] Watch app uses haptics.
- [x] Watch journals persist offline in a Codable file.
- [x] Watch app stores pairing code, vault URL, active athlete ID, and device token.
- [x] Watch app can redeem a pairing code and sync pending journals directly to the vault.
- [x] WatchConnectivity relay exists as best effort.
- [!] Apple Watch For Your Kids hardware path is not verified yet.
- [ ] Optional CoreMotion pitch-marker bursts are not implemented.

Evidence:

- `Pitcher/apple/Sources/PitcherWatchApp/WatchAppModel.swift`
- `Pitcher/apple/Sources/PitcherWatchApp/WatchRootView.swift`
- `Pitcher/apple/Sources/PitcherWatchApp/PitchingSessionJournalStore.swift`
- `Pitcher/apple/Sources/PitcherWatchApp/WatchConnectivityBridge.swift`
- `Pitcher/docs/apple-watch-for-your-kids-spike.md`

## Vault API and Persistence

Status: [~] In progress

- [x] Vapor 4 package exists for `PitcherVault`.
- [x] Fluent models and migrations exist for guardian accounts, athletes, roles, consents, devices, pairing codes, throwing sessions, throwing events, pitch markers, media assets, mechanical observations, sync cursors, and audit events.
- [x] API routes exist for auth, athletes, sessions, sync, media upload metadata, media completion, device pairing, Watch session upload, and athlete deletion.
- [x] Tests cover athlete lifecycle, media upload metadata, idempotent auth and athlete creation, idempotent session creation, sync cursors, Watch code redemption, Watch token scope, and Watch upload idempotency.
- [~] Sign in with Apple verification is mocked.
- [~] KMS and object storage are stubbed.
- [~] Pull sync currently returns an empty record list.

Evidence:

- `Pitcher/backend/Sources/PitcherVault/routes.swift`
- `Pitcher/backend/Sources/PitcherVault/Models.swift`
- `Pitcher/backend/Sources/PitcherVault/Migrations.swift`
- `Pitcher/backend/Sources/PitcherVault/Services.swift`
- `Pitcher/backend/Tests/PitcherVaultTests/PitcherVaultTests.swift`

## Privacy and Compliance

Status: [~] In progress

- [x] First-slice privacy architecture is documented.
- [x] Under-13 athletes are explicitly supported as parent-managed profiles.
- [x] Consent can be recorded at athlete creation.
- [x] Per-athlete envelope encryption metadata is created with a development stub.
- [x] Audit events are written for key vault actions.
- [x] First build excludes ads and third-party analytics by plan.
- [~] Production KMS, real object storage, retention policies, export, and verified deletion remain pending.
- [!] COPPA, App Review, Kids Category, and privacy-policy review remain pending before beta.

Evidence:

- `Pitcher/docs/privacy-architecture.md`
- `Pitcher/backend/Sources/PitcherVault/Services.swift`
- `Pitcher/backend/Sources/PitcherVault/routes.swift`
- `Pitcher/backend/Tests/PitcherVaultTests/PitcherVaultTests.swift`

## Current Verification Results

Status: [x] Done

These checks were run locally on August 12, 2026:

- [x] `cd Pitcher/apple && swift run PitcherValidation`
- [x] `cd Pitcher/apple && swift test`
- [x] `cd Pitcher/backend && swift test`
- [x] Source search for excluded legacy runtime markers in `Pitcher/apple`, `Pitcher/backend`, `Pitcher/schemas`, and `Pitcher/models`.

Pending verification:

- [!] `cd Pitcher/apple && xcodegen generate` because `xcodegen` is not installed locally.
- [!] iPhone, Watch, and Mac generated Xcode target builds.
- [!] Apple Watch For Your Kids physical hardware validation.
- [!] Real Sign in with Apple, KMS, object storage, and production Postgres deployment.
