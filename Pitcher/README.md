# Pitcher Passport

Pitcher Passport is a standalone native Apple consumer product for parent-managed youth pitching history. It is derived only from the Greenfield Apple skeleton and has no runtime dependency on an institutional platform or the previous native core crates.

## First Slice

- `apple/`: iPhone, Apple Watch, Mac, shared Swift domain, validation, and shared tests.
- `backend/`: Vapor 4 vault API with Fluent migrations for parent accounts, athletes, roles, consent, devices, sessions, throwing events, media, observations, sync cursors, and audit events.
- `schemas/`: portable archive schema.
- `models/`: product/domain model notes.
- `docs/`: privacy and hardware-spike notes.

## Developer Roadmap

- [Developer roadmap](docs/developer-roadmap.md): milestone plan with parent tasks, child checklists, acceptance checks, and owner notes.
- [Completed so far](docs/completed-so-far.md): evidence-based inventory of implemented work and current verification status.
- [Release gates](docs/release-gates.md): MVP, hardware validation, beta, and production-readiness checklists.

## Verification

```sh
cd apple
swift run PitcherValidation
swift test

cd ../backend
swift test
```

The Apple app targets are defined in `apple/project.yml` and expect XcodeGen to generate an `.xcodeproj`.
