# Release Gates

Last reviewed: August 12, 2026

This file defines the gates for moving Pitcher Passport from the current first slice to MVP, hardware validation, beta, and production launch.

## Gate 1: Local MVP Complete

Status: [~] In progress

Goal: iPhone, Watch, Mac shell, shared domain, and vault can run locally as a coherent parent-managed product slice.

Checklist:

- [x] Product is forked under `Pitcher/`.
- [x] Pitcher shared validation passes.
- [x] Pitcher Apple package tests pass.
- [x] Pitcher backend tests pass.
- [x] iPhone can create athlete profiles, record sessions, show rest status, capture video metadata, and push sync envelopes.
- [x] Watch can record and preserve local sessions.
- [x] Vault can accept parent, athlete, session, sync, media metadata, device pairing, and Watch session requests.
- [~] Sync pull and reconciliation are incomplete.
- [!] XcodeGen project generation is pending local tool installation.
- [!] Generated iPhone, Watch, and Mac target builds are pending.

Exit criteria:

- `swift run PitcherValidation`, Apple package tests, and backend tests pass.
- XcodeGen generates the project successfully.
- Generated app targets compile.
- The local vault round trip is manually verified from iPhone and Watch simulator or device.

## Gate 2: Watch Hardware Validation

Status: [!] Blocked/needs verification

Goal: prove the Watch product works for a child who does not own an iPhone.

Checklist:

- [!] Install the standalone Watch app on an Apple Watch configured through Apple Watch For Your Kids.
- [!] Confirm supported Watch model, watchOS version, cellular/Wi-Fi behavior, and region constraints.
- [!] Pair the Watch to an athlete with a parent-generated code.
- [!] Confirm the device token is athlete-scoped in the vault.
- [!] Record a session offline.
- [!] Add manual pitch markers.
- [!] Relaunch or restart and confirm the journal is preserved.
- [!] Reconnect and sync to the vault.
- [!] Confirm synced records attach to the correct athlete and parent account.

Exit criteria:

- The Watch can complete session capture and delayed sync without the child owning an iPhone.
- Any Apple Watch For Your Kids limitations are documented in `apple-watch-for-your-kids-spike.md`.
- Product copy and setup flow reflect the verified hardware behavior.

## Gate 3: Private Beta Ready

Status: [ ] Not started

Goal: support a small external test group without development auth, stub infrastructure, or misleading privacy claims.

Checklist:

- [ ] Replace local parent-auth stub with real Sign in with Apple token verification.
- [ ] Replace development bearer tokens with durable, hashed server-side tokens or sessions.
- [ ] Replace KMS stub with production envelope encryption.
- [ ] Replace object-storage stub with real presigned upload and completion validation.
- [ ] Implement video-byte upload from iPhone after upload URL issuance.
- [ ] Implement pull sync and deterministic conflict handling.
- [ ] Add per-record dirty state, retry, and sync failure visibility.
- [ ] Add retention, export, and deletion workflows.
- [ ] Add privacy policy, support contact, and data-deletion contact paths.
- [ ] Re-review Little League, Apple Watch, Apple Vision, Apple App Review, and COPPA sources.
- [ ] Add CI for Apple package tests, backend tests, schema validation, and core route smoke tests.

Exit criteria:

- No beta workflow depends on local development credentials or stub cloud services.
- Privacy policy and App Store privacy answers match actual data behavior.
- Beta testers can create athletes, record sessions, capture video, pair Watch, sync, export, and request deletion.

## Gate 4: Production Launch Ready

Status: [ ] Not started

Goal: launch with operational durability, privacy controls, and support readiness.

Checklist:

- [ ] Production infrastructure is reproducible and documented.
- [ ] Database migrations are rehearsed against a staging Postgres environment.
- [ ] Object storage lifecycle, backup, retention, and deletion behavior are verified.
- [ ] KMS key access is least-privilege and auditable.
- [ ] Server logs avoid sensitive child data.
- [ ] Audit event retention is defined.
- [ ] Incident response, account recovery, and support procedures are documented.
- [ ] App Store submission metadata is reviewed for child privacy and non-diagnostic mechanics language.
- [ ] Policy source review is repeated close to release date.
- [ ] TestFlight feedback, crash reports, and support issues are triaged before release.

Exit criteria:

- Release candidate passes all local, CI, device, and backend staging checks.
- Legal/privacy review approves under-13 data handling and consent.
- App Store metadata and in-app copy avoid unsupported medical, injury, or diagnostic claims.
- Production monitoring and support workflows are live.

## External Source Review

Re-check these official sources before private beta and production release:

- Little League pitch count and rest rules: https://www.littleleague.org/playing-rules/pitch-count/
- Apple Watch For Your Kids requirements and limitations: https://support.apple.com/en-us/109036
- Apple Vision body-pose API documentation: https://developer.apple.com/documentation/vision/detecting-human-body-poses-in-images
- Apple App Review Guidelines: https://developer.apple.com/app-store/review/guidelines/
- FTC COPPA guidance: https://www.ftc.gov/business-guidance/resources/childrens-online-privacy-protection-rule-not-just-kids-sites

