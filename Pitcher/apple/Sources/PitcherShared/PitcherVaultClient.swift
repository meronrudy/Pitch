import Foundation

public struct VaultConfiguration: Codable, Equatable, Sendable {
    public var baseURL: URL
    public var bearerToken: String?

    public init(baseURL: URL, bearerToken: String? = nil) {
        self.baseURL = baseURL
        self.bearerToken = bearerToken
    }
}

public struct VaultSyncResponse: Codable, Equatable, Sendable {
    public var accepted: Int
    public var cursor: String?

    public init(accepted: Int, cursor: String? = nil) {
        self.accepted = accepted
        self.cursor = cursor
    }
}

public struct WatchSessionUploadResponse: Codable, Equatable, Sendable {
    public var sessionID: UUID
    public var acceptedPitchMarkers: Int

    public init(sessionID: UUID, acceptedPitchMarkers: Int) {
        self.sessionID = sessionID
        self.acceptedPitchMarkers = acceptedPitchMarkers
    }
}

public struct VaultAuthResponse: Codable, Equatable, Sendable {
    public var accountID: UUID
    public var bearerToken: String

    public init(accountID: UUID, bearerToken: String) {
        self.accountID = accountID
        self.bearerToken = bearerToken
    }
}

public struct VaultAthleteResponse: Codable, Equatable, Sendable {
    public var id: UUID
    public var givenName: String
    public var familyName: String
    public var dateOfBirth: Date
    public var handedness: String
    public var consentCapturedAt: Date?
    public var kmsKeyID: String

    public init(
        id: UUID,
        givenName: String,
        familyName: String,
        dateOfBirth: Date,
        handedness: String,
        consentCapturedAt: Date?,
        kmsKeyID: String
    ) {
        self.id = id
        self.givenName = givenName
        self.familyName = familyName
        self.dateOfBirth = dateOfBirth
        self.handedness = handedness
        self.consentCapturedAt = consentCapturedAt
        self.kmsKeyID = kmsKeyID
    }
}

public struct VaultMediaUploadRequest: Codable, Equatable, Sendable {
    public var athleteID: UUID
    public var sessionID: UUID
    public var filename: String
    public var contentType: String
    public var byteCount: Int?

    public init(
        athleteID: UUID,
        sessionID: UUID,
        filename: String,
        contentType: String,
        byteCount: Int? = nil
    ) {
        self.athleteID = athleteID
        self.sessionID = sessionID
        self.filename = filename
        self.contentType = contentType
        self.byteCount = byteCount
    }
}

public struct VaultSessionResponse: Codable, Equatable, Sendable {
    public var id: UUID
    public var athleteID: UUID
    public var type: String
    public var title: String
    public var startedAt: Date
    public var endedAt: Date?
    public var status: String

    public init(
        id: UUID,
        athleteID: UUID,
        type: String,
        title: String,
        startedAt: Date,
        endedAt: Date?,
        status: String
    ) {
        self.id = id
        self.athleteID = athleteID
        self.type = type
        self.title = title
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.status = status
    }
}

public struct VaultMediaUploadResponse: Codable, Equatable, Sendable {
    public var mediaID: UUID
    public var objectKey: String
    public var uploadURL: String

    public init(mediaID: UUID, objectKey: String, uploadURL: String) {
        self.mediaID = mediaID
        self.objectKey = objectKey
        self.uploadURL = uploadURL
    }
}

public struct VaultDevicePairResponse: Codable, Equatable, Sendable {
    public var deviceID: UUID
    public var athleteID: UUID
    public var deviceToken: String

    public init(deviceID: UUID, athleteID: UUID, deviceToken: String) {
        self.deviceID = deviceID
        self.athleteID = athleteID
        self.deviceToken = deviceToken
    }
}

public struct WatchSessionUploadRequest: Codable, Equatable, Sendable {
    public var id: UUID
    public var athleteID: UUID
    public var startedAt: Date
    public var endedAt: Date?
    public var pitchMarkers: [WatchPitchMarkerUpload]

    public init(journal: PitchingSessionJournal) {
        self.id = journal.id
        self.athleteID = journal.athleteID
        self.startedAt = journal.startedAt
        self.endedAt = journal.endedAt
        self.pitchMarkers = journal.pitchMarkers.map(WatchPitchMarkerUpload.init(marker:))
    }
}

public struct WatchPitchMarkerUpload: Codable, Equatable, Sendable {
    public var id: UUID
    public var sequenceNumber: Int
    public var timestamp: Date
    public var secondsFromSessionStart: Double?

    public init(marker: PitchMarker) {
        self.id = marker.id
        self.sequenceNumber = marker.sequenceNumber
        self.timestamp = marker.timestamp
        self.secondsFromSessionStart = marker.secondsFromSessionStart
    }
}

public actor PitcherVaultClient {
    private let configuration: VaultConfiguration
    private let session: URLSession
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    public init(configuration: VaultConfiguration, session: URLSession = .shared) {
        self.configuration = configuration
        self.session = session
        self.encoder = JSONEncoder()
        self.decoder = JSONDecoder()
        self.encoder.dateEncodingStrategy = .iso8601
        self.decoder.dateDecodingStrategy = .iso8601
    }

    public func postSync(_ envelope: SyncEnvelope) async throws -> VaultSyncResponse {
        let request = try makeRequest(path: "/v1/sync", method: "POST", body: envelope)
        let (data, response) = try await session.data(for: request)
        try validate(response: response)
        return try decoder.decode(VaultSyncResponse.self, from: data)
    }

    public func authenticateWithApple(
        identityToken: String,
        authorizationCode: String? = nil,
        email: String? = nil,
        displayName: String? = nil
    ) async throws -> VaultAuthResponse {
        let body = VaultAppleAuthRequest(
            identityToken: identityToken,
            authorizationCode: authorizationCode,
            email: email,
            displayName: displayName
        )
        let request = try makeRequest(path: "/v1/auth/apple", method: "POST", body: body, includeAuthorization: false)
        let (data, response) = try await session.data(for: request)
        try validate(response: response)
        return try decoder.decode(VaultAuthResponse.self, from: data)
    }

    public func createAthlete(_ athlete: AthleteProfile) async throws -> VaultAthleteResponse {
        let body = VaultCreateAthleteRequest(
            id: athlete.id,
            givenName: athlete.givenName,
            familyName: athlete.familyName,
            dateOfBirth: athlete.dateOfBirth,
            handedness: athlete.handedness.rawValue,
            consentCapturedAt: athlete.consentCapturedAt
        )
        let request = try makeRequest(path: "/v1/athletes", method: "POST", body: body)
        let (data, response) = try await session.data(for: request)
        try validate(response: response)
        return try decoder.decode(VaultAthleteResponse.self, from: data)
    }

    public func createSession(_ sessionRecord: ThrowingSession) async throws -> VaultSessionResponse {
        let body = VaultCreateSessionRequest(
            id: sessionRecord.id,
            athleteID: sessionRecord.athleteID,
            type: sessionRecord.type.rawValue,
            title: sessionRecord.title,
            startedAt: sessionRecord.startedAt,
            endedAt: sessionRecord.endedAt
        )
        let request = try makeRequest(path: "/v1/sessions", method: "POST", body: body)
        let (data, response) = try await session.data(for: request)
        try validate(response: response)
        return try decoder.decode(VaultSessionResponse.self, from: data)
    }

    public func requestMediaUpload(_ upload: VaultMediaUploadRequest) async throws -> VaultMediaUploadResponse {
        let request = try makeRequest(path: "/v1/media/uploads", method: "POST", body: upload)
        let (data, response) = try await session.data(for: request)
        try validate(response: response)
        return try decoder.decode(VaultMediaUploadResponse.self, from: data)
    }

    public func pairDevice(
        athleteID: UUID?,
        pairingCode: String,
        deviceName: String
    ) async throws -> VaultDevicePairResponse {
        let body = VaultDevicePairRequest(
            athleteID: athleteID,
            pairingCode: pairingCode,
            deviceName: deviceName
        )
        let request = try makeRequest(path: "/v1/devices/pair", method: "POST", body: body, includeAuthorization: athleteID != nil)
        let (data, response) = try await session.data(for: request)
        try validate(response: response)
        return try decoder.decode(VaultDevicePairResponse.self, from: data)
    }

    public func postWatchSession(_ journal: PitchingSessionJournal) async throws -> WatchSessionUploadResponse {
        let request = try makeRequest(path: "/v1/watch/sessions", method: "POST", body: WatchSessionUploadRequest(journal: journal))
        let (data, response) = try await session.data(for: request)
        try validate(response: response)
        return try decoder.decode(WatchSessionUploadResponse.self, from: data)
    }

    private func makeRequest<Body: Encodable>(
        path: String,
        method: String,
        body: Body,
        includeAuthorization: Bool = true
    ) throws -> URLRequest {
        let url = configuration.baseURL.appending(path: path)
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if includeAuthorization, let token = configuration.bearerToken {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        request.httpBody = try encoder.encode(body)
        return request
    }

    private func validate(response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse,
              (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
    }
}

private struct VaultAppleAuthRequest: Codable, Equatable, Sendable {
    var identityToken: String
    var authorizationCode: String?
    var email: String?
    var displayName: String?
}

private struct VaultCreateAthleteRequest: Codable, Equatable, Sendable {
    var id: UUID
    var givenName: String
    var familyName: String
    var dateOfBirth: Date
    var handedness: String
    var consentCapturedAt: Date?
}

private struct VaultCreateSessionRequest: Codable, Equatable, Sendable {
    var id: UUID
    var athleteID: UUID
    var type: String
    var title: String
    var startedAt: Date
    var endedAt: Date?
}

private struct VaultDevicePairRequest: Codable, Equatable, Sendable {
    var athleteID: UUID?
    var pairingCode: String
    var deviceName: String
}
