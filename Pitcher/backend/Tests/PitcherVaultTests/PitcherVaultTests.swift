import Fluent
import XCTVapor
@testable import PitcherVault

final class PitcherVaultTests: XCTestCase {
    func testAthleteLifecycleAndMediaUpload() async throws {
        let app = try await makeTestApp()
        addTeardownBlock {
            try await app.asyncShutdown()
        }

        let auth = try await authorize(app)
        let athlete = try await createAthlete(app, token: auth.bearerToken)
        XCTAssertEqual(athlete.givenName, "Meron")
        XCTAssertTrue(athlete.kmsKeyID.contains("local-dev-kms"))

        let session = try await createSession(app, token: auth.bearerToken, athleteID: athlete.id)
        XCTAssertEqual(session.athleteID, athlete.id)

        try await app.test(.POST, "v1/media/uploads", beforeRequest: { req in
            req.headers.bearerAuthorization = BearerAuthorization(token: auth.bearerToken)
            try req.content.encode(MediaUploadRequest(
                athleteID: athlete.id,
                sessionID: session.id,
                filename: "bullpen.mov",
                contentType: "video/quicktime",
                byteCount: 1024
            ))
        }, afterResponse: { res async throws in
            XCTAssertEqual(res.status, .ok)
            let upload = try res.content.decode(MediaUploadResponse.self)
            XCTAssertEqual(upload.mediaID.uuidString.isEmpty, false)
            XCTAssertTrue(upload.uploadURL.contains("object-storage.local"))
        })
    }

    func testWatchTokenCannotWriteOtherAthlete() async throws {
        let app = try await makeTestApp()
        addTeardownBlock {
            try await app.asyncShutdown()
        }

        let auth = try await authorize(app)
        let athlete = try await createAthlete(app, token: auth.bearerToken)
        let otherAthlete = try await createAthlete(app, token: auth.bearerToken, givenName: "Other")

        let pair = try await pairWatch(app, token: auth.bearerToken, athleteID: athlete.id)
        try await app.test(.POST, "v1/watch/sessions", beforeRequest: { req in
            req.headers.bearerAuthorization = BearerAuthorization(token: pair.deviceToken)
            try req.content.encode(WatchSessionRequest(
                id: UUID(),
                athleteID: otherAthlete.id,
                startedAt: Date(),
                endedAt: Date(),
                pitchMarkers: []
            ))
        }, afterResponse: { res async throws in
            XCTAssertEqual(res.status, .forbidden)
        })
    }

    func testWatchSessionAcceptsSharedJournalMarkerShape() async throws {
        let app = try await makeTestApp()
        addTeardownBlock {
            try await app.asyncShutdown()
        }

        let auth = try await authorize(app)
        let athlete = try await createAthlete(app, token: auth.bearerToken)
        let pair = try await pairWatch(app, token: auth.bearerToken, athleteID: athlete.id)
        let sessionID = UUID()
        let markerID = UUID()
        let now = Date()
        let body = SharedJournalRequest(
            id: sessionID,
            athleteID: athlete.id,
            startedAt: now,
            endedAt: now,
            pitchMarkers: [
                SharedJournalMarker(
                    metadata: SharedJournalMetadata(id: markerID),
                    sequenceNumber: 1,
                    timestamp: now,
                    secondsFromSessionStart: 3
                )
            ]
        )

        try await app.test(.POST, "v1/watch/sessions", beforeRequest: { req in
            req.headers.bearerAuthorization = BearerAuthorization(token: pair.deviceToken)
            try req.content.encode(body)
        }, afterResponse: { res async throws in
            XCTAssertEqual(res.status, .ok)
            let response = try res.content.decode(WatchSessionResponse.self)
            XCTAssertEqual(response.sessionID, sessionID)
            XCTAssertEqual(response.acceptedPitchMarkers, 1)
        })
    }

    func testWatchCanRedeemPairingCodeWithoutGuardianToken() async throws {
        let app = try await makeTestApp()
        addTeardownBlock {
            try await app.asyncShutdown()
        }

        let auth = try await authorize(app)
        let athlete = try await createAthlete(app, token: auth.bearerToken)
        _ = try await pairWatch(app, token: auth.bearerToken, athleteID: athlete.id, pairingCode: "654321")

        try await app.test(.POST, "v1/devices/pair", beforeRequest: { req in
            try req.content.encode(DevicePairRequest(
                athleteID: nil,
                pairingCode: "654321",
                deviceName: "Standalone Child Watch"
            ))
        }, afterResponse: { res async throws in
            XCTAssertEqual(res.status, .ok)
            let response = try res.content.decode(DevicePairResponse.self)
            XCTAssertEqual(response.athleteID, athlete.id)
            XCTAssertTrue(response.deviceToken.hasPrefix("watch-"))
        })
    }

    func testWatchSessionUploadIsIdempotent() async throws {
        let app = try await makeTestApp()
        addTeardownBlock {
            try await app.asyncShutdown()
        }

        let auth = try await authorize(app)
        let athlete = try await createAthlete(app, token: auth.bearerToken)
        let pair = try await pairWatch(app, token: auth.bearerToken, athleteID: athlete.id)
        let sessionID = UUID()
        let markerID = UUID()
        let body = WatchSessionRequest(
            id: sessionID,
            athleteID: athlete.id,
            startedAt: Date(),
            endedAt: Date(),
            pitchMarkers: [
                WatchPitchMarkerDTO(
                    id: markerID,
                    sequenceNumber: 1,
                    timestamp: Date(),
                    secondsFromSessionStart: 4
                )
            ]
        )

        for _ in 0..<2 {
            try await app.test(.POST, "v1/watch/sessions", beforeRequest: { req in
                req.headers.bearerAuthorization = BearerAuthorization(token: pair.deviceToken)
                try req.content.encode(body)
            }, afterResponse: { res async throws in
                XCTAssertEqual(res.status, .ok)
            })
        }

        let sessionCount = try await ThrowingSessionModel.query(on: app.db).filter(\.$id == sessionID).count()
        let markerCount = try await PitchMarkerModel.query(on: app.db).filter(\.$id == markerID).count()
        let eventCount = try await ThrowingEventModel.query(on: app.db).filter(\.$sessionID == sessionID).count()
        XCTAssertEqual(sessionCount, 1)
        XCTAssertEqual(markerCount, 1)
        XCTAssertEqual(eventCount, 1)
    }

    func testSyncEnvelopeIsIdempotentBySequenceCursor() async throws {
        let app = try await makeTestApp()
        addTeardownBlock {
            try await app.asyncShutdown()
        }

        let auth = try await authorize(app)
        let athlete = try await createAthlete(app, token: auth.bearerToken)
        let recordID = UUID()
        let envelope = SyncEnvelopeDTO(
            id: UUID(),
            athleteID: athlete.id,
            sequence: 7,
            records: [
                SyncRecordDTO(
                    id: UUID(),
                    recordType: "ThrowingEvent",
                    recordID: recordID,
                    operation: "upsert",
                    encodedPayload: Data("{}".utf8),
                    checksum: "checksum"
                )
            ]
        )

        try await app.test(.POST, "v1/sync", beforeRequest: { req in
            req.headers.bearerAuthorization = BearerAuthorization(token: auth.bearerToken)
            try req.content.encode(envelope)
        }, afterResponse: { res async throws in
            XCTAssertEqual(res.status, .ok)
            let response = try res.content.decode(VaultSyncResponseDTO.self)
            XCTAssertEqual(response.accepted, 1)
            XCTAssertTrue(response.cursor?.contains("seq:7") == true)
        })
    }

    func testCreateSessionIsIdempotentForClientGeneratedID() async throws {
        let app = try await makeTestApp()
        addTeardownBlock {
            try await app.asyncShutdown()
        }

        let auth = try await authorize(app)
        let athlete = try await createAthlete(app, token: auth.bearerToken)
        let sessionID = UUID()
        let request = CreateSessionRequest(
            id: sessionID,
            athleteID: athlete.id,
            type: "bullpen",
            title: "Bullpen",
            startedAt: Date(),
            endedAt: Date()
        )

        for _ in 0..<2 {
            try await app.test(.POST, "v1/sessions", beforeRequest: { req in
                req.headers.bearerAuthorization = BearerAuthorization(token: auth.bearerToken)
                try req.content.encode(request)
            }, afterResponse: { res async throws in
                XCTAssertEqual(res.status, .ok)
                let response = try res.content.decode(SessionResponse.self)
                XCTAssertEqual(response.id, sessionID)
            })
        }

        let count = try await ThrowingSessionModel.query(on: app.db).filter(\.$id == sessionID).count()
        XCTAssertEqual(count, 1)
    }

    func testAuthAndAthleteCreateAreIdempotent() async throws {
        let app = try await makeTestApp()
        addTeardownBlock {
            try await app.asyncShutdown()
        }

        var firstAuth: AuthResponse?
        var secondAuth: AuthResponse?
        let token = "stable-parent-token"
        try await app.test(.POST, "v1/auth/apple", beforeRequest: { req in
            try req.content.encode(AppleAuthRequest(identityToken: token, authorizationCode: nil, email: nil, displayName: "Parent"))
        }, afterResponse: { res async throws in
            XCTAssertEqual(res.status, .ok)
            firstAuth = try res.content.decode(AuthResponse.self)
        })
        try await app.test(.POST, "v1/auth/apple", beforeRequest: { req in
            try req.content.encode(AppleAuthRequest(identityToken: token, authorizationCode: nil, email: nil, displayName: "Parent"))
        }, afterResponse: { res async throws in
            XCTAssertEqual(res.status, .ok)
            secondAuth = try res.content.decode(AuthResponse.self)
        })
        XCTAssertEqual(firstAuth?.accountID, secondAuth?.accountID)

        let auth = try XCTUnwrap(firstAuth)
        let athleteID = UUID()
        let request = CreateAthleteRequest(
            id: athleteID,
            givenName: "Meron",
            familyName: "Jr.",
            dateOfBirth: Date(timeIntervalSince1970: 1_493_596_800),
            handedness: "right",
            consentCapturedAt: Date()
        )
        for _ in 0..<2 {
            try await app.test(.POST, "v1/athletes", beforeRequest: { req in
                req.headers.bearerAuthorization = BearerAuthorization(token: auth.bearerToken)
                try req.content.encode(request)
            }, afterResponse: { res async throws in
                XCTAssertEqual(res.status, .ok)
                let athlete = try res.content.decode(AthleteResponse.self)
                XCTAssertEqual(athlete.id, athleteID)
            })
        }
    }

    private func makeTestApp() async throws -> Application {
        let app = try await Application.make(.testing)
        try configure(app, useInMemorySQLite: true)
        try await app.autoMigrate()
        return app
    }

    private func authorize(_ app: Application) async throws -> AuthResponse {
        var response: AuthResponse?
        try await app.test(.POST, "v1/auth/apple", beforeRequest: { req in
            try req.content.encode(AppleAuthRequest(
                identityToken: UUID().uuidString,
                authorizationCode: nil,
                email: "parent@example.com",
                displayName: "Parent"
            ))
        }, afterResponse: { res async throws in
            XCTAssertEqual(res.status, .ok)
            response = try res.content.decode(AuthResponse.self)
        })
        return try XCTUnwrap(response)
    }

    private func createAthlete(
        _ app: Application,
        token: String,
        givenName: String = "Meron"
    ) async throws -> AthleteResponse {
        var response: AthleteResponse?
        try await app.test(.POST, "v1/athletes", beforeRequest: { req in
            req.headers.bearerAuthorization = BearerAuthorization(token: token)
            try req.content.encode(CreateAthleteRequest(
                id: nil,
                givenName: givenName,
                familyName: "Jr.",
                dateOfBirth: Date(timeIntervalSince1970: 1_493_596_800),
                handedness: "right",
                consentCapturedAt: Date()
            ))
        }, afterResponse: { res async throws in
            XCTAssertEqual(res.status, .ok)
            response = try res.content.decode(AthleteResponse.self)
        })
        return try XCTUnwrap(response)
    }

    private func createSession(
        _ app: Application,
        token: String,
        athleteID: UUID
    ) async throws -> SessionResponse {
        var response: SessionResponse?
        try await app.test(.POST, "v1/sessions", beforeRequest: { req in
            req.headers.bearerAuthorization = BearerAuthorization(token: token)
            try req.content.encode(CreateSessionRequest(
                id: nil,
                athleteID: athleteID,
                type: "game",
                title: "Little League Game",
                startedAt: Date(),
                endedAt: Date()
            ))
        }, afterResponse: { res async throws in
            XCTAssertEqual(res.status, .ok)
            response = try res.content.decode(SessionResponse.self)
        })
        return try XCTUnwrap(response)
    }

    private func pairWatch(
        _ app: Application,
        token: String,
        athleteID: UUID,
        pairingCode: String = "123456"
    ) async throws -> DevicePairResponse {
        var response: DevicePairResponse?
        try await app.test(.POST, "v1/devices/pair", beforeRequest: { req in
            req.headers.bearerAuthorization = BearerAuthorization(token: token)
            try req.content.encode(DevicePairRequest(
                athleteID: athleteID,
                pairingCode: pairingCode,
                deviceName: "Child Watch"
            ))
        }, afterResponse: { res async throws in
            XCTAssertEqual(res.status, .ok)
            response = try res.content.decode(DevicePairResponse.self)
        })
        return try XCTUnwrap(response)
    }
}

private struct SharedJournalRequest: Content {
    var id: UUID
    var athleteID: UUID
    var startedAt: Date
    var endedAt: Date?
    var pitchMarkers: [SharedJournalMarker]
}

private struct SharedJournalMarker: Content {
    var metadata: SharedJournalMetadata
    var sequenceNumber: Int
    var timestamp: Date
    var secondsFromSessionStart: Double?
}

private struct SharedJournalMetadata: Content {
    var id: UUID
}
