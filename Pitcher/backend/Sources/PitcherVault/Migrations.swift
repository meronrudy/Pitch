import Fluent
import Foundation

struct CreateVaultTables: AsyncMigration {
    func prepare(on database: Database) async throws {
        try await database.schema(GuardianAccountModel.schema)
            .id()
            .field("apple_subject", .string, .required)
            .field("email", .string)
            .field("display_name", .string, .required)
            .field("schema_version", .int, .required)
            .field("created_at", .datetime)
            .field("updated_at", .datetime)
            .unique(on: "apple_subject")
            .create()

        try await database.schema(AthleteModel.schema)
            .id()
            .field("guardian_account_id", .uuid, .required, .references(GuardianAccountModel.schema, "id", onDelete: .cascade))
            .field("given_name", .string, .required)
            .field("family_name", .string, .required)
            .field("date_of_birth", .datetime, .required)
            .field("handedness", .string, .required)
            .field("consent_captured_at", .datetime)
            .field("wrapped_data_key", .data, .required)
            .field("kms_key_id", .string, .required)
            .field("schema_version", .int, .required)
            .field("created_at", .datetime)
            .field("updated_at", .datetime)
            .create()

        try await database.schema(AthleteRoleModel.schema)
            .id()
            .field("athlete_id", .uuid, .required, .references(AthleteModel.schema, "id", onDelete: .cascade))
            .field("account_id", .uuid, .required, .references(GuardianAccountModel.schema, "id", onDelete: .cascade))
            .field("role", .string, .required)
            .field("expires_at", .datetime)
            .field("created_at", .datetime)
            .create()

        try await database.schema(ConsentModel.schema)
            .id()
            .field("athlete_id", .uuid, .required, .references(AthleteModel.schema, "id", onDelete: .cascade))
            .field("guardian_account_id", .uuid, .required, .references(GuardianAccountModel.schema, "id", onDelete: .cascade))
            .field("kind", .string, .required)
            .field("captured_at", .datetime, .required)
            .field("created_at", .datetime)
            .create()

        try await database.schema(DeviceModel.schema)
            .id()
            .field("athlete_id", .uuid, .required, .references(AthleteModel.schema, "id", onDelete: .cascade))
            .field("device_name", .string, .required)
            .field("platform", .string, .required)
            .field("token_hash", .string, .required)
            .field("created_at", .datetime)
            .field("updated_at", .datetime)
            .unique(on: "token_hash")
            .create()

        try await database.schema(DevicePairingCodeModel.schema)
            .id()
            .field("athlete_id", .uuid, .required, .references(AthleteModel.schema, "id", onDelete: .cascade))
            .field("code", .string, .required)
            .field("expires_at", .datetime, .required)
            .field("claimed_at", .datetime)
            .field("created_at", .datetime)
            .unique(on: "code")
            .create()

        try await database.schema(ThrowingSessionModel.schema)
            .id()
            .field("athlete_id", .uuid, .required, .references(AthleteModel.schema, "id", onDelete: .cascade))
            .field("type", .string, .required)
            .field("title", .string, .required)
            .field("started_at", .datetime, .required)
            .field("ended_at", .datetime)
            .field("status", .string, .required)
            .field("created_at", .datetime)
            .field("updated_at", .datetime)
            .create()

        try await database.schema(ThrowingEventModel.schema)
            .id()
            .field("athlete_id", .uuid, .required, .references(AthleteModel.schema, "id", onDelete: .cascade))
            .field("session_id", .uuid, .required, .references(ThrowingSessionModel.schema, "id", onDelete: .cascade))
            .field("category", .string, .required)
            .field("count", .int, .required)
            .field("occurred_at", .datetime, .required)
            .field("note", .string)
            .field("created_at", .datetime)
            .create()

        try await database.schema(PitchMarkerModel.schema)
            .id()
            .field("athlete_id", .uuid, .required, .references(AthleteModel.schema, "id", onDelete: .cascade))
            .field("session_id", .uuid, .required, .references(ThrowingSessionModel.schema, "id", onDelete: .cascade))
            .field("sequence_number", .int, .required)
            .field("timestamp", .datetime, .required)
            .field("seconds_from_session_start", .double)
            .field("source", .string, .required)
            .field("created_at", .datetime)
            .create()

        try await database.schema(MediaAssetModel.schema)
            .id()
            .field("athlete_id", .uuid, .required, .references(AthleteModel.schema, "id", onDelete: .cascade))
            .field("session_id", .uuid, .required, .references(ThrowingSessionModel.schema, "id", onDelete: .cascade))
            .field("object_key", .string, .required)
            .field("content_type", .string, .required)
            .field("byte_count", .int)
            .field("upload_state", .string, .required)
            .field("created_at", .datetime)
            .field("updated_at", .datetime)
            .create()

        try await database.schema(MechanicalObservationModel.schema)
            .id()
            .field("athlete_id", .uuid, .required, .references(AthleteModel.schema, "id", onDelete: .cascade))
            .field("session_id", .uuid, .required, .references(ThrowingSessionModel.schema, "id", onDelete: .cascade))
            .field("media_id", .uuid, .references(MediaAssetModel.schema, "id", onDelete: .setNull))
            .field("kind", .string, .required)
            .field("model_version", .string, .required)
            .field("confidence", .double, .required)
            .field("metrics_payload", .data, .required)
            .field("observed_at", .datetime, .required)
            .field("created_at", .datetime)
            .create()

        try await database.schema(SyncCursorModel.schema)
            .id()
            .field("athlete_id", .uuid, .required, .references(AthleteModel.schema, "id", onDelete: .cascade))
            .field("account_or_device_id", .uuid, .required)
            .field("cursor", .string, .required)
            .field("last_sequence", .int, .required)
            .field("created_at", .datetime)
            .field("updated_at", .datetime)
            .unique(on: "athlete_id", "account_or_device_id")
            .create()

        try await database.schema(AuditEventModel.schema)
            .id()
            .field("athlete_id", .uuid, .required, .references(AthleteModel.schema, "id", onDelete: .cascade))
            .field("actor_account_id", .uuid)
            .field("type", .string, .required)
            .field("happened_at", .datetime, .required)
            .field("details", .string, .required)
            .field("created_at", .datetime)
            .create()
    }

    func revert(on database: Database) async throws {
        for schema in [
            AuditEventModel.schema,
            SyncCursorModel.schema,
            MechanicalObservationModel.schema,
            MediaAssetModel.schema,
            PitchMarkerModel.schema,
            ThrowingEventModel.schema,
            ThrowingSessionModel.schema,
            DevicePairingCodeModel.schema,
            DeviceModel.schema,
            ConsentModel.schema,
            AthleteRoleModel.schema,
            AthleteModel.schema,
            GuardianAccountModel.schema
        ] {
            try await database.schema(schema).delete()
        }
    }
}
