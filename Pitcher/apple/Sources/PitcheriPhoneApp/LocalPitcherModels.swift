#if os(iOS)
import Foundation
import SwiftData

@Model
final class LocalAthleteMirror {
    @Attribute(.unique) var id: UUID
    var guardianAccountID: UUID
    var givenName: String
    var familyName: String
    var dateOfBirth: Date
    var handednessRaw: String
    var consentCapturedAt: Date?
    var vaultCreatedAt: Date?
    var lastSyncedAt: Date?
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        guardianAccountID: UUID,
        givenName: String,
        familyName: String,
        dateOfBirth: Date,
        handednessRaw: String,
        consentCapturedAt: Date? = nil,
        vaultCreatedAt: Date? = nil,
        lastSyncedAt: Date? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.guardianAccountID = guardianAccountID
        self.givenName = givenName
        self.familyName = familyName
        self.dateOfBirth = dateOfBirth
        self.handednessRaw = handednessRaw
        self.consentCapturedAt = consentCapturedAt
        self.vaultCreatedAt = vaultCreatedAt
        self.lastSyncedAt = lastSyncedAt
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var displayName: String {
        [givenName, familyName].filter { !$0.isEmpty }.joined(separator: " ")
    }

    var handedness: ThrowingHandedness {
        ThrowingHandedness(rawValue: handednessRaw) ?? .right
    }

    func leagueAge(for date: Date = Date(), calendar: Calendar = .current) -> Int {
        let year = calendar.component(.year, from: date)
        return sharedProfile().leagueAge(forSeasonYear: year, calendar: calendar)
    }

    func sharedProfile() -> AthleteProfile {
        AthleteProfile(
            id: id,
            givenName: givenName,
            familyName: familyName,
            dateOfBirth: dateOfBirth,
            handedness: handedness,
            guardianAccountID: guardianAccountID,
            consentCapturedAt: consentCapturedAt,
            createdAt: createdAt
        )
    }
}

@Model
final class LocalThrowingSessionMirror {
    @Attribute(.unique) var id: UUID
    var athleteID: UUID
    var typeRaw: String
    var title: String
    var startedAt: Date
    var endedAt: Date?
    var statusRaw: String
    var note: String?
    var lastSyncedAt: Date?
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        athleteID: UUID,
        typeRaw: String,
        title: String,
        startedAt: Date = Date(),
        endedAt: Date? = nil,
        statusRaw: String,
        note: String? = nil,
        lastSyncedAt: Date? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.athleteID = athleteID
        self.typeRaw = typeRaw
        self.title = title
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.statusRaw = statusRaw
        self.note = note
        self.lastSyncedAt = lastSyncedAt
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var type: ThrowingSessionType {
        ThrowingSessionType(rawValue: typeRaw) ?? .other
    }

    func sharedSession() -> ThrowingSession {
        ThrowingSession(
            id: id,
            athleteID: athleteID,
            type: type,
            title: title,
            startedAt: startedAt,
            endedAt: endedAt,
            status: ThrowingSessionStatus(rawValue: statusRaw) ?? .completed,
            note: note
        )
    }
}

@Model
final class LocalThrowingEventMirror {
    @Attribute(.unique) var id: UUID
    var athleteID: UUID
    var sessionID: UUID
    var categoryRaw: String
    var count: Int
    var occurredAt: Date
    var note: String?
    var lastSyncedAt: Date?

    init(
        id: UUID = UUID(),
        athleteID: UUID,
        sessionID: UUID,
        categoryRaw: String,
        count: Int,
        occurredAt: Date = Date(),
        note: String? = nil,
        lastSyncedAt: Date? = nil
    ) {
        self.id = id
        self.athleteID = athleteID
        self.sessionID = sessionID
        self.categoryRaw = categoryRaw
        self.count = count
        self.occurredAt = occurredAt
        self.note = note
        self.lastSyncedAt = lastSyncedAt
    }

    var category: ThrowingEventCategory {
        ThrowingEventCategory(rawValue: categoryRaw) ?? .otherThrow
    }

    func sharedEvent() -> ThrowingEvent {
        ThrowingEvent(
            id: id,
            athleteID: athleteID,
            sessionID: sessionID,
            category: category,
            count: count,
            occurredAt: occurredAt,
            note: note
        )
    }
}

@Model
final class LocalVideoAssetMirror {
    @Attribute(.unique) var id: UUID
    var athleteID: UUID
    var sessionID: UUID
    var localIdentifier: String?
    var capturePresetRaw: String
    var uploadStateRaw: String
    var remoteObjectKey: String?
    var lastSyncedAt: Date?
    var createdAt: Date

    init(
        id: UUID = UUID(),
        athleteID: UUID,
        sessionID: UUID,
        localIdentifier: String?,
        capturePresetRaw: String,
        uploadStateRaw: String,
        remoteObjectKey: String? = nil,
        lastSyncedAt: Date? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.athleteID = athleteID
        self.sessionID = sessionID
        self.localIdentifier = localIdentifier
        self.capturePresetRaw = capturePresetRaw
        self.uploadStateRaw = uploadStateRaw
        self.remoteObjectKey = remoteObjectKey
        self.lastSyncedAt = lastSyncedAt
        self.createdAt = createdAt
    }

    func sharedVideo() -> VideoAsset {
        VideoAsset(
            id: id,
            athleteID: athleteID,
            sessionID: sessionID,
            localIdentifier: localIdentifier,
            remoteObjectKey: remoteObjectKey,
            capturePreset: VideoCapturePreset(rawValue: capturePresetRaw) ?? .unknown,
            uploadState: MediaUploadState(rawValue: uploadStateRaw) ?? .localOnly,
            createdAt: createdAt
        )
    }
}

@Model
final class LocalMechanicalObservationMirror {
    @Attribute(.unique) var id: UUID
    var athleteID: UUID
    var sessionID: UUID
    var videoAssetID: UUID?
    var kindRaw: String
    var confidence: Double
    var modelVersion: String
    var observedAt: Date
    var summary: String
    var lastSyncedAt: Date?

    init(observation: MechanicalObservation) {
        self.id = observation.id
        self.athleteID = observation.athleteID
        self.sessionID = observation.sessionID
        self.videoAssetID = observation.sourceVideoID
        self.kindRaw = observation.kind.rawValue
        self.confidence = observation.confidence
        self.modelVersion = observation.modelVersion
        self.observedAt = observation.observedAt
        self.summary = observation.metrics
            .map { "\($0.name): \(Int($0.value.rounded())) \($0.unit)" }
            .joined(separator: ", ")
        self.lastSyncedAt = nil
    }

    func syncSnapshot() -> LocalMechanicalObservationSnapshot {
        LocalMechanicalObservationSnapshot(
            id: id,
            athleteID: athleteID,
            sessionID: sessionID,
            videoAssetID: videoAssetID,
            kind: kindRaw,
            confidence: confidence,
            modelVersion: modelVersion,
            observedAt: observedAt,
            summary: summary
        )
    }
}

struct LocalMechanicalObservationSnapshot: Codable {
    var id: UUID
    var athleteID: UUID
    var sessionID: UUID
    var videoAssetID: UUID?
    var kind: String
    var confidence: Double
    var modelVersion: String
    var observedAt: Date
    var summary: String
}
#endif
