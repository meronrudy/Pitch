import Fluent
import Foundation
import Vapor

final class GuardianAccountModel: Model, @unchecked Sendable {
    static let schema = "guardian_accounts"

    @ID(key: .id) var id: UUID?
    @Field(key: "apple_subject") var appleSubject: String
    @OptionalField(key: "email") var email: String?
    @Field(key: "display_name") var displayName: String
    @Field(key: "schema_version") var schemaVersion: Int
    @Timestamp(key: "created_at", on: .create) var createdAt: Date?
    @Timestamp(key: "updated_at", on: .update) var updatedAt: Date?

    init() {}

    init(id: UUID? = nil, appleSubject: String, email: String?, displayName: String, schemaVersion: Int = 1) {
        self.id = id
        self.appleSubject = appleSubject
        self.email = email
        self.displayName = displayName
        self.schemaVersion = schemaVersion
    }
}

final class AthleteModel: Model, @unchecked Sendable {
    static let schema = "athletes"

    @ID(key: .id) var id: UUID?
    @Field(key: "guardian_account_id") var guardianAccountID: UUID
    @Field(key: "given_name") var givenName: String
    @Field(key: "family_name") var familyName: String
    @Field(key: "date_of_birth") var dateOfBirth: Date
    @Field(key: "handedness") var handedness: String
    @OptionalField(key: "consent_captured_at") var consentCapturedAt: Date?
    @Field(key: "wrapped_data_key") var wrappedDataKey: Data
    @Field(key: "kms_key_id") var kmsKeyID: String
    @Field(key: "schema_version") var schemaVersion: Int
    @Timestamp(key: "created_at", on: .create) var createdAt: Date?
    @Timestamp(key: "updated_at", on: .update) var updatedAt: Date?

    init() {}

    init(
        id: UUID? = nil,
        guardianAccountID: UUID,
        givenName: String,
        familyName: String,
        dateOfBirth: Date,
        handedness: String,
        consentCapturedAt: Date?,
        wrappedDataKey: Data,
        kmsKeyID: String,
        schemaVersion: Int = 1
    ) {
        self.id = id
        self.guardianAccountID = guardianAccountID
        self.givenName = givenName
        self.familyName = familyName
        self.dateOfBirth = dateOfBirth
        self.handedness = handedness
        self.consentCapturedAt = consentCapturedAt
        self.wrappedDataKey = wrappedDataKey
        self.kmsKeyID = kmsKeyID
        self.schemaVersion = schemaVersion
    }
}

final class AthleteRoleModel: Model, @unchecked Sendable {
    static let schema = "athlete_roles"

    @ID(key: .id) var id: UUID?
    @Field(key: "athlete_id") var athleteID: UUID
    @Field(key: "account_id") var accountID: UUID
    @Field(key: "role") var role: String
    @OptionalField(key: "expires_at") var expiresAt: Date?
    @Timestamp(key: "created_at", on: .create) var createdAt: Date?

    init() {}

    init(id: UUID? = nil, athleteID: UUID, accountID: UUID, role: String, expiresAt: Date? = nil) {
        self.id = id
        self.athleteID = athleteID
        self.accountID = accountID
        self.role = role
        self.expiresAt = expiresAt
    }
}

final class ConsentModel: Model, @unchecked Sendable {
    static let schema = "consents"

    @ID(key: .id) var id: UUID?
    @Field(key: "athlete_id") var athleteID: UUID
    @Field(key: "guardian_account_id") var guardianAccountID: UUID
    @Field(key: "kind") var kind: String
    @Field(key: "captured_at") var capturedAt: Date
    @Timestamp(key: "created_at", on: .create) var createdAt: Date?

    init() {}

    init(id: UUID? = nil, athleteID: UUID, guardianAccountID: UUID, kind: String, capturedAt: Date) {
        self.id = id
        self.athleteID = athleteID
        self.guardianAccountID = guardianAccountID
        self.kind = kind
        self.capturedAt = capturedAt
    }
}

final class DeviceModel: Model, @unchecked Sendable {
    static let schema = "devices"

    @ID(key: .id) var id: UUID?
    @Field(key: "athlete_id") var athleteID: UUID
    @Field(key: "device_name") var deviceName: String
    @Field(key: "platform") var platform: String
    @Field(key: "token_hash") var tokenHash: String
    @Timestamp(key: "created_at", on: .create) var createdAt: Date?
    @Timestamp(key: "updated_at", on: .update) var updatedAt: Date?

    init() {}

    init(id: UUID? = nil, athleteID: UUID, deviceName: String, platform: String, tokenHash: String) {
        self.id = id
        self.athleteID = athleteID
        self.deviceName = deviceName
        self.platform = platform
        self.tokenHash = tokenHash
    }
}

final class DevicePairingCodeModel: Model, @unchecked Sendable {
    static let schema = "device_pairing_codes"

    @ID(key: .id) var id: UUID?
    @Field(key: "athlete_id") var athleteID: UUID
    @Field(key: "code") var code: String
    @Field(key: "expires_at") var expiresAt: Date
    @OptionalField(key: "claimed_at") var claimedAt: Date?
    @Timestamp(key: "created_at", on: .create) var createdAt: Date?

    init() {}

    init(id: UUID? = nil, athleteID: UUID, code: String, expiresAt: Date, claimedAt: Date? = nil) {
        self.id = id
        self.athleteID = athleteID
        self.code = code
        self.expiresAt = expiresAt
        self.claimedAt = claimedAt
    }
}

final class ThrowingSessionModel: Model, @unchecked Sendable {
    static let schema = "throwing_sessions"

    @ID(key: .id) var id: UUID?
    @Field(key: "athlete_id") var athleteID: UUID
    @Field(key: "type") var type: String
    @Field(key: "title") var title: String
    @Field(key: "started_at") var startedAt: Date
    @OptionalField(key: "ended_at") var endedAt: Date?
    @Field(key: "status") var status: String
    @Timestamp(key: "created_at", on: .create) var createdAt: Date?
    @Timestamp(key: "updated_at", on: .update) var updatedAt: Date?

    init() {}

    init(id: UUID? = nil, athleteID: UUID, type: String, title: String, startedAt: Date, endedAt: Date?, status: String) {
        self.id = id
        self.athleteID = athleteID
        self.type = type
        self.title = title
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.status = status
    }
}

final class ThrowingEventModel: Model, @unchecked Sendable {
    static let schema = "throwing_events"

    @ID(key: .id) var id: UUID?
    @Field(key: "athlete_id") var athleteID: UUID
    @Field(key: "session_id") var sessionID: UUID
    @Field(key: "category") var category: String
    @Field(key: "count") var count: Int
    @Field(key: "occurred_at") var occurredAt: Date
    @OptionalField(key: "note") var note: String?
    @Timestamp(key: "created_at", on: .create) var createdAt: Date?

    init() {}

    init(id: UUID? = nil, athleteID: UUID, sessionID: UUID, category: String, count: Int, occurredAt: Date, note: String? = nil) {
        self.id = id
        self.athleteID = athleteID
        self.sessionID = sessionID
        self.category = category
        self.count = count
        self.occurredAt = occurredAt
        self.note = note
    }
}

final class PitchMarkerModel: Model, @unchecked Sendable {
    static let schema = "pitch_markers"

    @ID(key: .id) var id: UUID?
    @Field(key: "athlete_id") var athleteID: UUID
    @Field(key: "session_id") var sessionID: UUID
    @Field(key: "sequence_number") var sequenceNumber: Int
    @Field(key: "timestamp") var timestamp: Date
    @OptionalField(key: "seconds_from_session_start") var secondsFromSessionStart: Double?
    @Field(key: "source") var source: String
    @Timestamp(key: "created_at", on: .create) var createdAt: Date?

    init() {}

    init(id: UUID? = nil, athleteID: UUID, sessionID: UUID, sequenceNumber: Int, timestamp: Date, secondsFromSessionStart: Double?, source: String) {
        self.id = id
        self.athleteID = athleteID
        self.sessionID = sessionID
        self.sequenceNumber = sequenceNumber
        self.timestamp = timestamp
        self.secondsFromSessionStart = secondsFromSessionStart
        self.source = source
    }
}

final class MediaAssetModel: Model, @unchecked Sendable {
    static let schema = "media_assets"

    @ID(key: .id) var id: UUID?
    @Field(key: "athlete_id") var athleteID: UUID
    @Field(key: "session_id") var sessionID: UUID
    @Field(key: "object_key") var objectKey: String
    @Field(key: "content_type") var contentType: String
    @OptionalField(key: "byte_count") var byteCount: Int?
    @Field(key: "upload_state") var uploadState: String
    @Timestamp(key: "created_at", on: .create) var createdAt: Date?
    @Timestamp(key: "updated_at", on: .update) var updatedAt: Date?

    init() {}

    init(id: UUID? = nil, athleteID: UUID, sessionID: UUID, objectKey: String, contentType: String, byteCount: Int?, uploadState: String) {
        self.id = id
        self.athleteID = athleteID
        self.sessionID = sessionID
        self.objectKey = objectKey
        self.contentType = contentType
        self.byteCount = byteCount
        self.uploadState = uploadState
    }
}

final class MechanicalObservationModel: Model, @unchecked Sendable {
    static let schema = "mechanical_observations"

    @ID(key: .id) var id: UUID?
    @Field(key: "athlete_id") var athleteID: UUID
    @Field(key: "session_id") var sessionID: UUID
    @OptionalField(key: "media_id") var mediaID: UUID?
    @Field(key: "kind") var kind: String
    @Field(key: "model_version") var modelVersion: String
    @Field(key: "confidence") var confidence: Double
    @Field(key: "metrics_payload") var metricsPayload: Data
    @Field(key: "observed_at") var observedAt: Date
    @Timestamp(key: "created_at", on: .create) var createdAt: Date?

    init() {}
}

final class SyncCursorModel: Model, @unchecked Sendable {
    static let schema = "sync_cursors"

    @ID(key: .id) var id: UUID?
    @Field(key: "athlete_id") var athleteID: UUID
    @Field(key: "account_or_device_id") var accountOrDeviceID: UUID
    @Field(key: "cursor") var cursor: String
    @Field(key: "last_sequence") var lastSequence: Int
    @Timestamp(key: "updated_at", on: .update) var updatedAt: Date?
    @Timestamp(key: "created_at", on: .create) var createdAt: Date?

    init() {}

    init(id: UUID? = nil, athleteID: UUID, accountOrDeviceID: UUID, cursor: String, lastSequence: Int) {
        self.id = id
        self.athleteID = athleteID
        self.accountOrDeviceID = accountOrDeviceID
        self.cursor = cursor
        self.lastSequence = lastSequence
    }
}

final class AuditEventModel: Model, @unchecked Sendable {
    static let schema = "audit_events"

    @ID(key: .id) var id: UUID?
    @Field(key: "athlete_id") var athleteID: UUID
    @OptionalField(key: "actor_account_id") var actorAccountID: UUID?
    @Field(key: "type") var type: String
    @Field(key: "happened_at") var happenedAt: Date
    @Field(key: "details") var details: String
    @Timestamp(key: "created_at", on: .create) var createdAt: Date?

    init() {}

    init(id: UUID? = nil, athleteID: UUID, actorAccountID: UUID?, type: String, happenedAt: Date = Date(), details: String = "") {
        self.id = id
        self.athleteID = athleteID
        self.actorAccountID = actorAccountID
        self.type = type
        self.happenedAt = happenedAt
        self.details = details
    }
}
