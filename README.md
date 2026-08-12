# Pitcher Passport

Pitcher Passport is a native Apple and first-party vault product for parent-managed youth pitching history. It tracks athlete profiles, throwing workload, Little League rest status, video capture, conservative on-device Vision observations, standalone Watch sessions, and offline sync to a private vault.

The active product lives under `Pitcher/`.

## What It Includes

- `Pitcher/apple/`: iPhone, Apple Watch, Mac, shared Swift domain, validation, and shared tests.
- `Pitcher/backend/`: Vapor 4 vault API with Fluent migrations for parent accounts, athletes, roles, consent, devices, sessions, throwing events, media, observations, sync cursors, and audit events.
- `Pitcher/schemas/`: portable archive schema.
- `Pitcher/models/`: product and domain model notes.
- `Pitcher/docs/`: roadmap, completion ledger, release gates, implementation notes, privacy architecture, and Watch hardware-spike notes.

## Documentation

- [Pitcher Passport overview](Pitcher/README.md)
- [Pitcher Passport developer roadmap](Pitcher/docs/developer-roadmap.md)
- [Completed so far](Pitcher/docs/completed-so-far.md)
- [Release gates](Pitcher/docs/release-gates.md)
- [Implementation notes](Pitcher/docs/implementation-notes.md)
- [Privacy architecture](Pitcher/docs/privacy-architecture.md)
- [Apple Watch For Your Kids spike](Pitcher/docs/apple-watch-for-your-kids-spike.md)
- [Domain model notes](Pitcher/models/README.md)
- [Portable archive schema](Pitcher/schemas/pitcher_archive.schema.json)

## User Experience

- iPhone is the parent-managed command center for athlete profiles, throwing ledger, rest status, video capture, vault sync, and Watch pairing.
- Apple Watch records standalone pitching sessions with manual pitch markers, offline persistence, and delayed sync.
- Mac provides a read-only Passport and season-history review shell.

## Verification

```sh
cd Pitcher/apple
swift run PitcherValidation
swift test

cd ../backend
swift test
```

The Apple app targets are defined in `Pitcher/apple/project.yml` and expect XcodeGen to generate an `.xcodeproj`.

## Constraints

- First release is parent-managed and focused on youth pitching history.
- The vault is canonical; SwiftData and Watch local storage are offline mirrors.
- Throwing categories remain separate; total recorded throws are not treated as official game pitches.
- Video observations are review aids, not diagnosis, injury prediction, or medical advice.
- No ads or third-party analytics are included in the first build.
