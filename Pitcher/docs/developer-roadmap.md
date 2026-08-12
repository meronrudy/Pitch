# Pitcher Passport Developer Roadmap

Last reviewed: August 12, 2026

This roadmap tracks the native Apple plus first-party vault plan for Pitcher Passport. It is milestone-based, not calendar-based. The current source of truth is the `Pitcher/` tree in this repository.

## Status Legend

- [x] Done: implemented and locally verified.
- [~] In progress: useful implementation exists, but the milestone is not complete.
- [ ] Not started: no meaningful implementation yet.
- [!] Blocked/needs verification: implementation or plan depends on missing tooling, external review, hardware, credentials, or policy confirmation.

## Milestone 1: Product Fork + Apple Rename

Status: [~] In progress

Parent task: establish `Pitcher/` as a separate Apple-native product derived from the current Apple skeleton only.

Child tasks:

- [x] Create `Pitcher/` with `apple/`, `backend/`, `schemas/`, `models/`, and `docs/`.
- [x] Copy only the Apple skeleton into `Pitcher/apple`.
- [x] Rename Swift packages, targets, modules, resources, and bundle IDs to Pitcher names.
- [x] Remove runtime references to legacy physiology readiness, timer state, Rust linkage, and Rust FFI from `Pitcher/`.
- [x] Keep iPhone, Watch, and Mac app entrypoints in the Pitcher tree.
- [!] Generate and verify the Xcode project with XcodeGen once `xcodegen` is installed locally.
- [!] Compile iPhone, Watch, and Mac targets from the generated Xcode project after project generation.

Acceptance checks:

- Source search for excluded legacy runtime markers returns no matches in `Pitcher/apple`, `Pitcher/backend`, `Pitcher/schemas`, and `Pitcher/models`.
- `cd Pitcher/apple && swift run PitcherValidation` passes.
- `cd Pitcher/apple && xcodegen generate` succeeds once XcodeGen is available.
- Generated iPhone, Watch, and Mac schemes build in Xcode.

Owner notes:

- Do not reintroduce root-level readiness crates or Rust FFI into `Pitcher/`.

## Milestone 2: Shared Domain Model + Archive Schema

Status: [~] In progress

Parent task: make `PitcherShared` the stable app-domain interface for device storage, sync payloads, backend DTOs, and export.

Child tasks:

- [x] Define `Codable`, `Sendable`, `Identifiable` shared models for accounts, athletes, roles, teams, seasons, sessions, throwing events, pitch markers, rest rules, videos, observations, warnings, sync, audit, and manifests.
- [x] Keep throwing ledger categories explicit: game pitches, bullpen pitches, warmup throws, long toss, lessons, and other throws.
- [x] Preserve athlete-scoped metadata patterns with client IDs, athlete IDs, timestamps, source, device, schema version, and provenance.
- [x] Add the portable archive JSON schema.
- [x] Add shared tests for ledger separation, rest policy, manifest counts, and Watch upload mapping.
- [~] Expand archive schema coverage beyond generic athlete-scoped records into full typed record definitions.
- [~] Add migration/backward-compatibility tests before changing schema versions.

Acceptance checks:

- `swift test` in `Pitcher/apple` passes.
- JSON round-trip tests cover stable public model shapes.
- The archive schema validates representative athlete, season, session, workload, mechanics, warning, video, and provenance payloads.

Owner notes:

- Do not collapse total recorded throwing into official pitch count.
- Treat schema changes as public interface changes and require compatibility notes.

## Milestone 3: iPhone Parent Workflows

Status: [~] In progress

Parent task: make the iPhone app the parent-managed command center for athlete profile, ledger, rest status, video capture, vault settings, sync, and Watch pairing.

Child tasks:

- [x] Create parent-managed athlete profiles in local SwiftData.
- [x] Record local throwing sessions and event counts.
- [x] Show separated ledger totals and Little League rest status.
- [x] Capture or attach video to an athlete/session.
- [x] Store local Vision mechanical observations.
- [x] Configure vault URL and bearer token locally.
- [x] Use a local parent-auth stub for first-slice vault authentication.
- [x] Push athlete/session/event/video/observation records to the vault sync endpoint.
- [x] Generate parent-created Watch pairing codes.
- [~] Replace local parent-auth stub with real Sign in with Apple.
- [~] Add edit/delete flows for local athlete, session, event, and video records.
- [~] Add user-facing sync error detail, retry state, and conflict visibility.
- [ ] Add UI tests for create athlete, record session, video capture, sync, and pairing flows.

Acceptance checks:

- A parent can create an athlete, log game/bullpen/warmup entries, and see separate totals.
- Rest status uses game pitches only for official pitch limits.
- Video capture stores local metadata and mechanical observations without diagnostic language.
- Sync works after configuring a local vault server and authenticating.

Owner notes:

- UI language must say "mechanical observation" or "review recommended"; never claim diagnosis, injury probability, or medical prediction.
- Date of birth collection creates actual under-13 knowledge; consent and privacy tasks must stay paired with this workflow.

## Milestone 4: Watch Standalone Session Recorder

Status: [~] In progress

Parent task: make the Watch useful without the child owning an iPhone, with local capture first and sync later.

Child tasks:

- [x] Implement local append/update journal persistence with complete file protection.
- [x] Start and end pitching sessions on Watch.
- [x] Add manual `+ Pitch` markers with sequence number, timestamp, and elapsed seconds.
- [x] Show elapsed session time.
- [x] Use haptics for start, pitch marker, and completion.
- [x] Save pairing code and vault URL on Watch.
- [x] Redeem pairing code for an athlete-scoped Watch device token.
- [x] Sync pending Watch journals directly to the backend.
- [x] Relay synced journals over WatchConnectivity as best effort.
- [~] Add explicit retry controls and clearer per-journal failure messages.
- [ ] Add optional CoreMotion pitch-marker bursts after manual marker workflow is stable.
- [!] Test on Apple Watch For Your Kids hardware before calling Watch MVP complete.

Acceptance checks:

- A Watch can record a session offline and preserve it after app restart.
- Pairing code redemption produces a token that can write only to its athlete.
- Direct Watch sync posts session and pitch markers idempotently.
- Watch operation is verified on a family-member Watch without the child owning an iPhone.

Owner notes:

- The Watch is not a remote control for the parent iPhone.
- Manual pitch count remains the authoritative first-slice marker source.

## Milestone 5: Vault API + Persistence

Status: [~] In progress

Parent task: provide the first-party Vapor vault for account bootstrap, athlete management, session sync, media metadata, device pairing, and audit trails.

Child tasks:

- [x] Add Vapor 4 package with Fluent Postgres and in-memory SQLite test support.
- [x] Add migrations for guardian accounts, athletes, roles, consent, devices, pairing codes, sessions, events, pitch markers, media, observations, sync cursors, and audit events.
- [x] Implement `POST /v1/auth/apple`.
- [x] Implement `POST /v1/athletes` and `GET /v1/athletes`.
- [x] Implement `POST /v1/sessions` and `PATCH /v1/sessions/:id`.
- [x] Implement `POST /v1/sync` and `GET /v1/sync?since=cursor`.
- [x] Implement `POST /v1/media/uploads` and `POST /v1/media/:id/complete`.
- [x] Implement `POST /v1/devices/pair` and `POST /v1/watch/sessions`.
- [x] Implement `DELETE /v1/athletes/:id`.
- [x] Add backend tests for auth, athlete lifecycle, media upload metadata, sync idempotency, Watch pairing, Watch token scope, and Watch upload idempotency.
- [~] Replace mocked Apple identity handling with production Sign in with Apple verification.
- [~] Replace bearer-token development scheme with durable auth sessions and token hashing.
- [~] Store sync payloads as typed durable records or event log entries that can be pulled back to devices.

Acceptance checks:

- `swift test` in `Pitcher/backend` passes.
- Requests from a guardian cannot access another guardian's athlete.
- Watch token writes are limited to the paired athlete.
- Reposting the same client-generated session or Watch journal remains idempotent.

Owner notes:

- Keep in-memory SQLite for tests.
- Production should run against Postgres with migration validation before deployment.

## Milestone 6: Privacy, Consent, Encryption, and Audit

Status: [~] In progress

Parent task: make privacy requirements first-class for a parent-managed youth sports product.

Child tasks:

- [x] Document no ads and no third-party analytics for the first build.
- [x] Record parent consent when creating under-13 athlete profiles.
- [x] Create per-athlete encryption metadata at athlete creation.
- [x] Write audit events for athlete creation, sync, media upload request/completion, Watch pairing, and athlete deletion.
- [~] Replace `StubVaultCryptoService` with production KMS envelope encryption.
- [~] Replace `StubObjectStorageSigner` with real S3-compatible presigned uploads.
- [ ] Add retention policy docs and implementation by record type.
- [ ] Add export and verified deletion workflows with audit records.
- [ ] Complete COPPA/App Review privacy review before beta.

Acceptance checks:

- Under-13 athlete creation cannot proceed without parent consent.
- Production records use per-athlete envelope encryption and do not store raw device tokens.
- Export/delete actions produce auditable events.
- Privacy policy matches actual data collection and sharing behavior.

Owner notes:

- Do not add advertising SDKs or third-party analytics in the first build.
- Treat videos, photos, device identifiers, and birthdates as sensitive child data.

## Milestone 7: Video + Vision Observations

Status: [~] In progress

Parent task: support local video capture and conservative on-device Vision observations for review.

Child tasks:

- [x] Add iPhone video recorder wrapper.
- [x] Attach video metadata to a session or create a video session.
- [x] Run Apple Vision locally on the captured video's first frame.
- [x] Store observation confidence, model/API version, capture geometry, and source video ID.
- [x] Use non-diagnostic language in current UI.
- [~] Add manual pitch markers to video review.
- [~] Analyze multiple frames instead of first frame only.
- [~] Add observation filtering thresholds that are explicit and test-covered.
- [ ] Upload actual video bytes to object storage after receiving a presigned URL.
- [ ] Add reviewer-facing comparison views for change over time.

Acceptance checks:

- Capture works without Watch.
- Mechanical observations are stored only when confidence clears the conservative threshold.
- UI never presents injury probability, diagnosis, or automated medical recommendation.
- Video upload completion is verified against real object storage before production.

Owner notes:

- Vision output is a review aid, not validated biomechanics.
- Preserve source metadata so observations can be reprocessed if model versions change.

## Milestone 8: Sync, Offline, and Reconciliation

Status: [~] In progress

Parent task: make the vault canonical while keeping iPhone and Watch useful offline.

Child tasks:

- [x] Use SwiftData as the iPhone offline mirror.
- [x] Use a local Codable journal file as the Watch offline queue.
- [x] Push iPhone sync envelopes with sequence and checksums.
- [x] Push Watch session journals directly to the vault.
- [x] Maintain backend sync cursors.
- [~] Implement real pull sync records instead of returning an empty pull response.
- [~] Add conflict resolution rules for concurrent edits.
- [~] Track per-record dirty state instead of one pending count.
- [ ] Add sync retry scheduling and backoff.
- [ ] Add end-to-end tests that cover offline create, app restart, reconnect, and reconciliation.

Acceptance checks:

- Devices can create records offline and sync them later.
- Sync is idempotent for client-generated IDs.
- Pull sync reconstructs the vault's canonical state on a fresh device.
- Conflict behavior is deterministic and visible to the parent.

Owner notes:

- The vault remains canonical.
- Device mirrors should be recoverable from vault export or sync pull.

## Milestone 9: Mac Passport Review Shell

Status: [~] In progress

Parent task: keep the Mac target compiling as a read-only Passport and season-history review surface.

Child tasks:

- [x] Add a minimal Mac app shell.
- [x] Show athlete summary, archive version, seasons, warning timeline, and manifest counts.
- [~] Wire Mac shell to real local archives or vault exports.
- [~] Add archive import/open flow.
- [ ] Add read-only filters by season, team, workload, video, and warning.
- [!] Verify generated Mac target build after XcodeGen is available.

Acceptance checks:

- Mac app opens a sample passport without mutation controls.
- Mac UI clearly separates official pitches, bullpen pitches, and other throwing.
- Mac target compiles from generated Xcode project.

Owner notes:

- Keep Mac read-only until parent edit workflows and sync conflict rules are mature.

## Milestone 10: Hardware Spike

Status: [!] Blocked/needs verification

Parent task: verify Apple Watch For Your Kids constraints before declaring Watch MVP complete.

Child tasks:

- [!] Install standalone Watch app on a family-member Watch.
- [!] Pair or authenticate athlete from a parent-generated code.
- [!] Confirm redeemed Watch token is athlete-scoped.
- [!] Start a pitching session without a child-owned iPhone.
- [!] Add manual pitch markers.
- [!] Preserve session offline after app restart.
- [!] Reconnect after session and sync to the parent account.
- [!] Confirm correct athlete association in the vault.
- [!] Capture CoreMotion availability if motion support is enabled later.

Acceptance checks:

- Watch app is usable on a child Watch configured through Apple Watch For Your Kids.
- No workflow requires the child to own an iPhone.
- Offline data survives reboot/relaunch and syncs later.

Owner notes:

- See `apple-watch-for-your-kids-spike.md`.
- Hardware findings can change Watch pairing, networking, and background sync requirements.

## Milestone 11: Production Infrastructure

Status: [ ] Not started

Parent task: replace local development stubs with production services.

Child tasks:

- [ ] Containerize Vapor for deployment.
- [ ] Provision Postgres/RDS-compatible database and migration job.
- [ ] Provision S3-compatible object storage bucket and lifecycle policy.
- [ ] Provision KMS-style key management and envelope encryption flow.
- [ ] Add server-side structured logging and audit retention.
- [ ] Add backup/restore procedures.
- [ ] Add secrets management for database, KMS, object storage, and Sign in with Apple.
- [ ] Add CI checks for Apple package tests, backend tests, schema validation, and route smoke tests.

Acceptance checks:

- A new environment can be created from documented infrastructure variables.
- Backend deploy runs migrations safely and starts against Postgres.
- Video upload URLs write to real object storage.
- KMS-wrapped data keys are created per athlete.

Owner notes:

- Do not ship with stub KMS or stub object storage.
- Avoid infrastructure choices that make per-athlete export/delete difficult.

## Milestone 12: App Store / Compliance Readiness

Status: [ ] Not started

Parent task: prepare for external beta and release without overclaiming medical, youth safety, or privacy capabilities.

Child tasks:

- [ ] Create privacy policy that matches collected athlete, video, device, sync, and audit data.
- [ ] Prepare App Store nutrition labels.
- [ ] Decide whether the app is submitted outside the Kids Category as a parent-managed app.
- [ ] Review child-data collection against COPPA obligations.
- [ ] Review Apple App Review child safety, privacy, and health/medical language constraints.
- [ ] Add in-app consent, export, and deletion language.
- [ ] Add support and data-deletion contact flows.
- [ ] Review all mechanical observation copy for diagnostic or injury-prediction claims.
- [ ] Verify current Little League rules before release.

Acceptance checks:

- Legal/privacy review signs off on under-13 collection and consent.
- App Store metadata avoids medical diagnosis, injury prediction, and unsupported performance claims.
- External policy checklist is dated and linked to official sources.

Owner notes:

- Policy references are implementation inputs, not legal advice.
- Re-check official sources before beta and before App Store submission.

## Current Verification Commands

Run these after roadmap-relevant code changes:

```sh
cd Pitcher/apple
swift run PitcherValidation
swift test

cd ../backend
swift test

cd ../..
# Search Pitcher source, schemas, and model docs for excluded legacy runtime markers.
```

Run this once XcodeGen is installed:

```sh
cd Pitcher/apple
xcodegen generate
```

## External Policy Review Checklist

- [!] Little League pitch rules: verify daily pitch limits, rest thresholds, and consecutive-day restrictions at https://www.littleleague.org/playing-rules/pitch-count/.
- [!] Apple Watch For Your Kids: verify standalone Watch constraints and supported hardware at https://support.apple.com/en-us/109036.
- [!] Apple Vision: verify available body-pose APIs and platform support at https://developer.apple.com/documentation/vision/detecting-human-body-poses-in-images.
- [!] Apple App Review Guidelines: verify child privacy, Kids Category, analytics, advertising, health, and user-generated media constraints at https://developer.apple.com/app-store/review/guidelines/.
- [!] FTC COPPA guidance: verify under-13 actual-knowledge and parental-consent obligations at https://www.ftc.gov/business-guidance/resources/childrens-online-privacy-protection-rule-not-just-kids-sites.
