# Pitcher Vault

Vapor 4 service for the first-party Pitcher Passport athlete vault.

## Local Development

```sh
swift run PitcherVault migrate
swift run PitcherVault serve
```

Default PostgreSQL environment:

- `DATABASE_HOST=localhost`
- `DATABASE_PORT=5432`
- `DATABASE_USERNAME=pitcher`
- `DATABASE_PASSWORD=pitcher`
- `DATABASE_NAME=pitcher_vault`

Tests use in-memory SQLite:

```sh
swift test
```

## Implemented API Surface

- `POST /v1/auth/apple`
- `POST /v1/athletes`
- `GET /v1/athletes`
- `POST /v1/sessions`
- `PATCH /v1/sessions/:id`
- `POST /v1/sync`
- `GET /v1/sync?since=cursor`
- `POST /v1/media/uploads`
- `POST /v1/media/:id/complete`
- `POST /v1/devices/pair`
- `POST /v1/watch/sessions`
- `DELETE /v1/athletes/:id`

Apple auth, KMS, and object storage are currently explicit development stubs. The database shape and route contracts are ready for production adapters.
