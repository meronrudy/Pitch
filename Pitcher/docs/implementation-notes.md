# Implementation Notes

## Apple

The copied Greenfield Apple skeleton has been renamed to Pitcher modules and targets. The previous physiology and timer code was removed from the new product.

The iPhone app is the primary experience:

- parent-managed athlete profile
- throwing ledger
- Little League rest status
- session entry
- video capture or attach
- on-device Vision observation storage

The Watch app is optional and standalone:

- local pitching session journal
- manual pitch markers
- haptics
- offline persistence
- parent-generated pairing code redemption
- athlete-scoped device token storage
- direct vault sync when paired
- WatchConnectivity as best-effort relay

The Mac app is a minimal Passport/yearbook review shell.

## Backend

The Vapor vault exposes the planned `/v1` API surface with test coverage for account bootstrap, athlete creation, session upserts, media upload metadata, sync cursors, Watch pairing-code redemption, Watch token scoping, and idempotent Watch retries. Production Apple auth, KMS, object storage, and raw video upload adapters remain explicit follow-up work.
