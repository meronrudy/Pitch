import Fluent
import Foundation
import Vapor

public func routes(_ app: Application) throws {
    let v1 = app.grouped("v1")

    v1.post("auth", "apple") { req async throws -> AuthResponse in
        let payload = try req.content.decode(AppleAuthRequest.self)
        guard !payload.identityToken.isEmpty else {
            throw Abort(.badRequest, reason: "identityToken is required.")
        }
        let appleSubject = "mock:\(payload.identityToken)"
        if let existing = try await GuardianAccountModel.query(on: req.db)
            .filter(\.$appleSubject == appleSubject)
            .first(),
            let accountID = existing.id {
            return AuthResponse(accountID: accountID, bearerToken: "dev-\(accountID.uuidString)")
        }
        let account = GuardianAccountModel(
            appleSubject: appleSubject,
            email: payload.email,
            displayName: payload.displayName ?? "Parent"
        )
        try await account.save(on: req.db)
        guard let accountID = account.id else {
            throw Abort(.internalServerError)
        }
        return AuthResponse(accountID: accountID, bearerToken: "dev-\(accountID.uuidString)")
    }

    v1.post("athletes") { req async throws -> AthleteResponse in
        let guardianID = try req.guardianAccountID()
        let payload = try req.content.decode(CreateAthleteRequest.self)
        let athleteID = payload.id ?? UUID()
        if let existing = try await AthleteModel.find(athleteID, on: req.db) {
            guard existing.guardianAccountID == guardianID else {
                throw Abort(.forbidden, reason: "Guardian does not control this athlete.")
            }
            return existing.response()
        }
        let key = req.application.vaultCrypto.createAthleteKey(athleteID: athleteID)
        let athlete = AthleteModel(
            id: athleteID,
            guardianAccountID: guardianID,
            givenName: payload.givenName,
            familyName: payload.familyName,
            dateOfBirth: payload.dateOfBirth,
            handedness: payload.handedness,
            consentCapturedAt: payload.consentCapturedAt,
            wrappedDataKey: key.wrappedDataKey,
            kmsKeyID: key.kmsKeyID
        )
        try await athlete.save(on: req.db)
        try await AthleteRoleModel(
            athleteID: athleteID,
            accountID: guardianID,
            role: "parentController"
        ).save(on: req.db)
        if let consentAt = payload.consentCapturedAt {
            try await ConsentModel(
                athleteID: athleteID,
                guardianAccountID: guardianID,
                kind: "parentalConsent",
                capturedAt: consentAt
            ).save(on: req.db)
        }
        try await AuditEventModel(
            athleteID: athleteID,
            actorAccountID: guardianID,
            type: "athleteCreated",
            details: "server-kms-envelope-key-created"
        ).save(on: req.db)
        return athlete.response()
    }

    v1.get("athletes") { req async throws -> [AthleteResponse] in
        let guardianID = try req.guardianAccountID()
        let athletes = try await AthleteModel.query(on: req.db)
            .filter(\.$guardianAccountID == guardianID)
            .all()
        return athletes.map { $0.response() }
    }

    v1.post("sessions") { req async throws -> SessionResponse in
        let payload = try req.content.decode(CreateSessionRequest.self)
        _ = try await req.requireGuardianAccess(to: payload.athleteID)
        if let requestedID = payload.id,
           let existing = try await ThrowingSessionModel.find(requestedID, on: req.db) {
            guard existing.athleteID == payload.athleteID else {
                throw Abort(.forbidden, reason: "Session belongs to a different athlete.")
            }
            existing.type = payload.type
            existing.title = payload.title
            existing.startedAt = payload.startedAt
            existing.endedAt = payload.endedAt
            existing.status = payload.endedAt == nil ? "active" : "completed"
            try await existing.save(on: req.db)
            return existing.response()
        }
        let session = ThrowingSessionModel(
            id: payload.id ?? UUID(),
            athleteID: payload.athleteID,
            type: payload.type,
            title: payload.title,
            startedAt: payload.startedAt,
            endedAt: payload.endedAt,
            status: "completed"
        )
        try await session.save(on: req.db)
        return session.response()
    }

    v1.patch("sessions", ":sessionID") { req async throws -> SessionResponse in
        guard let sessionID = req.parameters.get("sessionID", as: UUID.self),
              let session = try await ThrowingSessionModel.find(sessionID, on: req.db) else {
            throw Abort(.notFound)
        }
        _ = try await req.requireGuardianAccess(to: session.athleteID)
        let payload = try req.content.decode(UpdateSessionRequest.self)
        if let title = payload.title { session.title = title }
        if let endedAt = payload.endedAt { session.endedAt = endedAt }
        if let status = payload.status { session.status = status }
        try await session.save(on: req.db)
        return session.response()
    }

    v1.post("sync") { req async throws -> VaultSyncResponseDTO in
        let envelope = try req.content.decode(SyncEnvelopeDTO.self)
        let actorID = try await req.requireGuardianAccess(to: envelope.athleteID)
        let cursor = "athlete:\(envelope.athleteID.uuidString):seq:\(envelope.sequence)"
        let existing = try await SyncCursorModel.query(on: req.db)
            .filter(\.$athleteID == envelope.athleteID)
            .filter(\.$accountOrDeviceID == actorID)
            .first()
        if let existing {
            existing.cursor = cursor
            existing.lastSequence = max(existing.lastSequence, envelope.sequence)
            try await existing.save(on: req.db)
        } else {
            try await SyncCursorModel(
                athleteID: envelope.athleteID,
                accountOrDeviceID: actorID,
                cursor: cursor,
                lastSequence: envelope.sequence
            ).save(on: req.db)
        }
        try await AuditEventModel(
            athleteID: envelope.athleteID,
            actorAccountID: actorID,
            type: "recordSynced",
            details: "\(envelope.records.count) records"
        ).save(on: req.db)
        return VaultSyncResponseDTO(accepted: envelope.records.count, cursor: cursor)
    }

    v1.get("sync") { req async throws -> SyncPullResponse in
        _ = try req.guardianAccountID()
        return SyncPullResponse(cursor: req.query[String.self, at: "since"], records: [])
    }

    v1.post("media", "uploads") { req async throws -> MediaUploadResponse in
        let payload = try req.content.decode(MediaUploadRequest.self)
        let guardianID = try await req.requireGuardianAccess(to: payload.athleteID)
        let mediaID = UUID()
        let objectKey = "\(payload.athleteID.uuidString)/videos/\(mediaID.uuidString)-\(payload.filename)"
        try await MediaAssetModel(
            id: mediaID,
            athleteID: payload.athleteID,
            sessionID: payload.sessionID,
            objectKey: objectKey,
            contentType: payload.contentType,
            byteCount: payload.byteCount,
            uploadState: "uploadRequested"
        ).save(on: req.db)
        try await AuditEventModel(
            athleteID: payload.athleteID,
            actorAccountID: guardianID,
            type: "mediaUploadRequested",
            details: objectKey
        ).save(on: req.db)
        return MediaUploadResponse(
            mediaID: mediaID,
            objectKey: objectKey,
            uploadURL: req.application.objectStorageSigner.presignedUploadURL(objectKey: objectKey, contentType: payload.contentType)
        )
    }

    v1.post("media", ":mediaID", "complete") { req async throws -> MediaCompleteResponse in
        guard let mediaID = req.parameters.get("mediaID", as: UUID.self),
              let media = try await MediaAssetModel.find(mediaID, on: req.db) else {
            throw Abort(.notFound)
        }
        let guardianID = try await req.requireGuardianAccess(to: media.athleteID)
        media.uploadState = "uploaded"
        try await media.save(on: req.db)
        try await AuditEventModel(
            athleteID: media.athleteID,
            actorAccountID: guardianID,
            type: "mediaUploadCompleted",
            details: media.objectKey
        ).save(on: req.db)
        return MediaCompleteResponse(mediaID: mediaID, uploadState: media.uploadState)
    }

    v1.post("devices", "pair") { req async throws -> DevicePairResponse in
        let payload = try req.content.decode(DevicePairRequest.self)
        let normalizedCode = payload.pairingCode.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalizedCode.isEmpty else {
            throw Abort(.badRequest, reason: "pairingCode is required.")
        }

        let athleteID: UUID
        let actorID: UUID?
        if let guardianID = try? req.guardianAccountID() {
            guard let requestedAthleteID = payload.athleteID else {
                throw Abort(.badRequest, reason: "athleteID is required when creating a pairing code.")
            }
            _ = try await req.requireGuardianAccess(to: requestedAthleteID)
            athleteID = requestedAthleteID
            actorID = guardianID
            if let existing = try await DevicePairingCodeModel.query(on: req.db)
                .filter(\.$code == normalizedCode)
                .first() {
                existing.athleteID = athleteID
                existing.expiresAt = Date().addingTimeInterval(15 * 60)
                existing.claimedAt = nil
                try await existing.save(on: req.db)
            } else {
                try await DevicePairingCodeModel(
                    athleteID: athleteID,
                    code: normalizedCode,
                    expiresAt: Date().addingTimeInterval(15 * 60)
                ).save(on: req.db)
            }
        } else {
            guard let pending = try await DevicePairingCodeModel.query(on: req.db)
                .filter(\.$code == normalizedCode)
                .first(),
                pending.claimedAt == nil,
                pending.expiresAt > Date() else {
                throw Abort(.forbidden, reason: "Pairing code is invalid or expired.")
            }
            athleteID = pending.athleteID
            actorID = nil
            pending.claimedAt = Date()
            try await pending.save(on: req.db)
        }

        let deviceID = UUID()
        let token = "watch-\(deviceID.uuidString)"
        try await DeviceModel(
            id: deviceID,
            athleteID: athleteID,
            deviceName: payload.deviceName,
            platform: "watch",
            tokenHash: token
        ).save(on: req.db)
        try await AuditEventModel(
            athleteID: athleteID,
            actorAccountID: actorID,
            type: "watchPaired",
            details: payload.deviceName
        ).save(on: req.db)
        return DevicePairResponse(deviceID: deviceID, athleteID: athleteID, deviceToken: token)
    }

    v1.post("watch", "sessions") { req async throws -> WatchSessionResponse in
        let payload = try req.content.decode(WatchSessionRequest.self)
        if let token = req.bearerToken(), token.hasPrefix("watch-") {
            guard let device = try await DeviceModel.query(on: req.db)
                .filter(\.$tokenHash == token)
                .first(),
                device.athleteID == payload.athleteID else {
                throw Abort(.forbidden, reason: "Watch token is not scoped to this athlete.")
            }
        } else {
            _ = try await req.requireGuardianAccess(to: payload.athleteID)
        }

        if let existing = try await ThrowingSessionModel.find(payload.id, on: req.db) {
            guard existing.athleteID == payload.athleteID else {
                throw Abort(.forbidden, reason: "Session belongs to a different athlete.")
            }
            existing.endedAt = payload.endedAt ?? existing.endedAt
            existing.status = payload.endedAt == nil ? existing.status : "completed"
            try await existing.save(on: req.db)
        } else {
            let session = ThrowingSessionModel(
                id: payload.id,
                athleteID: payload.athleteID,
                type: "bullpen",
                title: "Watch Pitching Session",
                startedAt: payload.startedAt,
                endedAt: payload.endedAt,
                status: payload.endedAt == nil ? "active" : "completed"
            )
            try await session.create(on: req.db)
        }
        if !payload.pitchMarkers.isEmpty {
            if let event = try await ThrowingEventModel.query(on: req.db)
                .filter(\.$sessionID == payload.id)
                .filter(\.$category == "bullpenPitch")
                .first() {
                event.count = payload.pitchMarkers.count
                event.occurredAt = payload.endedAt ?? payload.startedAt
                try await event.save(on: req.db)
            } else {
                try await ThrowingEventModel(
                    athleteID: payload.athleteID,
                    sessionID: payload.id,
                    category: "bullpenPitch",
                    count: payload.pitchMarkers.count,
                    occurredAt: payload.endedAt ?? payload.startedAt
                ).save(on: req.db)
            }
        }
        for marker in payload.pitchMarkers {
            if let existingMarker = try await PitchMarkerModel.find(marker.id, on: req.db) {
                existingMarker.sequenceNumber = marker.sequenceNumber
                existingMarker.timestamp = marker.timestamp
                existingMarker.secondsFromSessionStart = marker.secondsFromSessionStart
                try await existingMarker.save(on: req.db)
            } else {
                try await PitchMarkerModel(
                    id: marker.id,
                    athleteID: payload.athleteID,
                    sessionID: payload.id,
                    sequenceNumber: marker.sequenceNumber,
                    timestamp: marker.timestamp,
                    secondsFromSessionStart: marker.secondsFromSessionStart,
                    source: "watchButton"
                ).save(on: req.db)
            }
        }
        return WatchSessionResponse(sessionID: payload.id, acceptedPitchMarkers: payload.pitchMarkers.count)
    }

    v1.delete("athletes", ":athleteID") { req async throws -> HTTPStatus in
        guard let athleteID = req.parameters.get("athleteID", as: UUID.self),
              let athlete = try await AthleteModel.find(athleteID, on: req.db) else {
            throw Abort(.notFound)
        }
        let guardianID = try await req.requireGuardianAccess(to: athleteID)
        try await AuditEventModel(
            athleteID: athleteID,
            actorAccountID: guardianID,
            type: "athleteDeleted",
            details: "guardian-requested-delete"
        ).save(on: req.db)
        try await athlete.delete(on: req.db)
        return .noContent
    }
}

private extension AthleteModel {
    func response() -> AthleteResponse {
        AthleteResponse(
            id: id ?? UUID(),
            givenName: givenName,
            familyName: familyName,
            dateOfBirth: dateOfBirth,
            handedness: handedness,
            consentCapturedAt: consentCapturedAt,
            kmsKeyID: kmsKeyID
        )
    }
}

private extension ThrowingSessionModel {
    func response() -> SessionResponse {
        SessionResponse(
            id: id ?? UUID(),
            athleteID: athleteID,
            type: type,
            title: title,
            startedAt: startedAt,
            endedAt: endedAt,
            status: status
        )
    }
}
