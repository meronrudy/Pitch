# Domain Model Notes

The Swift shared module is the application truth for the first slice. Backend tables mirror the stable fields needed for sync, authorization, audit, media, and portable export.

## Persisted Record Rule

Athlete-scoped records preserve:

- client-generated `UUID`
- `athleteID`
- `createdAt` and `updatedAt`
- `source`
- `device`
- `schemaVersion`
- optional `provenance`

## Throwing Ledger

Throwing categories remain separate:

- `gamePitch`
- `bullpenPitch`
- `warmupThrow`
- `longToss`
- `lessonThrow`
- `otherThrow`

The app may show a total recorded throwing count, but it must not treat that total as an official pitch count.

## Mechanics

Vision observations are stored as conservative change-detection inputs with model version, confidence, capture geometry, and source video. The product language must stay away from diagnosis and injury-probability claims.
