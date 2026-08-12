import Foundation
import Vapor

struct AppleAuthRequest: Content {
    var identityToken: String
    var authorizationCode: String?
    var email: String?
    var displayName: String?
}

struct AuthResponse: Content {
    var accountID: UUID
    var bearerToken: String
}

struct CreateAthleteRequest: Content {
    var id: UUID?
    var givenName: String
    var familyName: String
    var dateOfBirth: Date
    var handedness: String
    var consentCapturedAt: Date?
}

struct AthleteResponse: Content {
    var id: UUID
    var givenName: String
    var familyName: String
    var dateOfBirth: Date
    var handedness: String
    var consentCapturedAt: Date?
    var kmsKeyID: String
}

struct CreateSessionRequest: Content {
    var id: UUID?
    var athleteID: UUID
    var type: String
    var title: String
    var startedAt: Date
    var endedAt: Date?
}

struct UpdateSessionRequest: Content {
    var title: String?
    var endedAt: Date?
    var status: String?
}

struct SessionResponse: Content {
    var id: UUID
    var athleteID: UUID
    var type: String
    var title: String
    var startedAt: Date
    var endedAt: Date?
    var status: String
}

struct SyncEnvelopeDTO: Content {
    var id: UUID
    var athleteID: UUID
    var sequence: Int
    var records: [SyncRecordDTO]
}

struct SyncRecordDTO: Content {
    var id: UUID
    var recordType: String
    var recordID: UUID
    var operation: String
    var encodedPayload: Data?
    var checksum: String
}

struct VaultSyncResponseDTO: Content {
    var accepted: Int
    var cursor: String?
}

struct SyncPullResponse: Content {
    var cursor: String?
    var records: [SyncRecordDTO]
}

struct MediaUploadRequest: Content {
    var athleteID: UUID
    var sessionID: UUID
    var filename: String
    var contentType: String
    var byteCount: Int?
}

struct MediaUploadResponse: Content {
    var mediaID: UUID
    var objectKey: String
    var uploadURL: String
}

struct MediaCompleteResponse: Content {
    var mediaID: UUID
    var uploadState: String
}

struct DevicePairRequest: Content {
    var athleteID: UUID?
    var pairingCode: String
    var deviceName: String
}

struct DevicePairResponse: Content {
    var deviceID: UUID
    var athleteID: UUID
    var deviceToken: String
}

struct WatchSessionRequest: Content {
    var id: UUID
    var athleteID: UUID
    var startedAt: Date
    var endedAt: Date?
    var pitchMarkers: [WatchPitchMarkerDTO]
}

struct WatchPitchMarkerDTO: Content {
    var id: UUID
    var sequenceNumber: Int
    var timestamp: Date
    var secondsFromSessionStart: Double?

    init(id: UUID, sequenceNumber: Int, timestamp: Date, secondsFromSessionStart: Double?) {
        self.id = id
        self.sequenceNumber = sequenceNumber
        self.timestamp = timestamp
        self.secondsFromSessionStart = secondsFromSessionStart
    }

    enum CodingKeys: String, CodingKey {
        case id
        case metadata
        case sequenceNumber
        case timestamp
        case secondsFromSessionStart
    }

    enum MetadataCodingKeys: String, CodingKey {
        case id
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let directID = try container.decodeIfPresent(UUID.self, forKey: .id) {
            id = directID
        } else {
            let metadata = try container.nestedContainer(keyedBy: MetadataCodingKeys.self, forKey: .metadata)
            id = try metadata.decode(UUID.self, forKey: .id)
        }
        sequenceNumber = try container.decode(Int.self, forKey: .sequenceNumber)
        timestamp = try container.decode(Date.self, forKey: .timestamp)
        secondsFromSessionStart = try container.decodeIfPresent(Double.self, forKey: .secondsFromSessionStart)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(sequenceNumber, forKey: .sequenceNumber)
        try container.encode(timestamp, forKey: .timestamp)
        try container.encodeIfPresent(secondsFromSessionStart, forKey: .secondsFromSessionStart)
    }
}

struct WatchSessionResponse: Content {
    var sessionID: UUID
    var acceptedPitchMarkers: Int
}
