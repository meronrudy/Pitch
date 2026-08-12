import Foundation

public enum PitcherSchema {
    public static let currentVersion = 1
    public static let archiveVersion = "pitcher-passport-1"
}

public enum RecordSource: String, Codable, CaseIterable, Sendable {
    case iphone
    case watch
    case mac
    case backend
    case imported
    case manual
}

public struct DeviceDescriptor: Codable, Equatable, Sendable {
    public var id: UUID
    public var name: String
    public var platform: RecordSource
    public var systemVersion: String?
    public var appVersion: String?

    public init(
        id: UUID = UUID(),
        name: String,
        platform: RecordSource,
        systemVersion: String? = nil,
        appVersion: String? = nil
    ) {
        self.id = id
        self.name = name
        self.platform = platform
        self.systemVersion = systemVersion
        self.appVersion = appVersion
    }
}

public struct RecordProvenance: Codable, Equatable, Sendable {
    public var originalIdentifier: String?
    public var importedFrom: String?
    public var algorithmVersion: String?
    public var notes: String?

    public init(
        originalIdentifier: String? = nil,
        importedFrom: String? = nil,
        algorithmVersion: String? = nil,
        notes: String? = nil
    ) {
        self.originalIdentifier = originalIdentifier
        self.importedFrom = importedFrom
        self.algorithmVersion = algorithmVersion
        self.notes = notes
    }
}

public struct AthleteScopedMetadata: Codable, Equatable, Sendable {
    public var id: UUID
    public var athleteID: UUID
    public var createdAt: Date
    public var updatedAt: Date
    public var source: RecordSource
    public var device: DeviceDescriptor?
    public var schemaVersion: Int
    public var provenance: RecordProvenance?

    public init(
        id: UUID = UUID(),
        athleteID: UUID,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        source: RecordSource,
        device: DeviceDescriptor? = nil,
        schemaVersion: Int = PitcherSchema.currentVersion,
        provenance: RecordProvenance? = nil
    ) {
        self.id = id
        self.athleteID = athleteID
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.source = source
        self.device = device
        self.schemaVersion = schemaVersion
        self.provenance = provenance
    }
}

public protocol AthleteScopedRecord: Identifiable, Codable, Sendable where ID == UUID {
    var metadata: AthleteScopedMetadata { get set }
}

public extension AthleteScopedRecord {
    var id: UUID { metadata.id }
    var athleteID: UUID { metadata.athleteID }
}

public struct GuardianAccount: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var appleSubject: String?
    public var email: String?
    public var displayName: String
    public var createdAt: Date
    public var updatedAt: Date
    public var schemaVersion: Int
    public var managedAthleteIDs: [UUID]

    public init(
        id: UUID = UUID(),
        appleSubject: String? = nil,
        email: String? = nil,
        displayName: String,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        schemaVersion: Int = PitcherSchema.currentVersion,
        managedAthleteIDs: [UUID] = []
    ) {
        self.id = id
        self.appleSubject = appleSubject
        self.email = email
        self.displayName = displayName
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.schemaVersion = schemaVersion
        self.managedAthleteIDs = managedAthleteIDs
    }
}

public enum AthleteAccessRole: String, Codable, CaseIterable, Sendable {
    case parentController
    case athleteViewer
    case athleteController
    case coachViewer
    case institutionalViewer
}

public enum ThrowingHandedness: String, Codable, CaseIterable, Sendable {
    case right
    case left
    case switchThrower
}

public struct AthleteProfile: AthleteScopedRecord, Equatable {
    public var metadata: AthleteScopedMetadata
    public var givenName: String
    public var familyName: String
    public var dateOfBirth: Date
    public var handedness: ThrowingHandedness
    public var heightInches: Double?
    public var weightPounds: Double?
    public var guardianAccountID: UUID
    public var consentCapturedAt: Date?
    public var maturedControlAt: Date?

    public init(
        id: UUID = UUID(),
        givenName: String,
        familyName: String,
        dateOfBirth: Date,
        handedness: ThrowingHandedness,
        heightInches: Double? = nil,
        weightPounds: Double? = nil,
        guardianAccountID: UUID,
        consentCapturedAt: Date? = nil,
        maturedControlAt: Date? = nil,
        createdAt: Date = Date(),
        source: RecordSource = .iphone
    ) {
        self.metadata = AthleteScopedMetadata(
            id: id,
            athleteID: id,
            createdAt: createdAt,
            updatedAt: createdAt,
            source: source
        )
        self.givenName = givenName
        self.familyName = familyName
        self.dateOfBirth = dateOfBirth
        self.handedness = handedness
        self.heightInches = heightInches
        self.weightPounds = weightPounds
        self.guardianAccountID = guardianAccountID
        self.consentCapturedAt = consentCapturedAt
        self.maturedControlAt = maturedControlAt
    }

    public var displayName: String {
        [givenName, familyName].filter { !$0.isEmpty }.joined(separator: " ")
    }

    public func age(on date: Date, calendar: Calendar = .current) -> Int {
        calendar.dateComponents([.year], from: dateOfBirth, to: date).year ?? 0
    }

    public func leagueAge(forSeasonYear seasonYear: Int, calendar: Calendar = .current) -> Int {
        var components = DateComponents()
        components.calendar = calendar
        components.year = seasonYear
        components.month = 8
        components.day = 31
        let cutoff = calendar.date(from: components) ?? Date()
        return age(on: cutoff, calendar: calendar)
    }
}

public enum TeamOrganizationType: String, Codable, CaseIterable, Sendable {
    case littleLeague
    case travel
    case middleSchool
    case highSchool
    case privateInstruction
    case showcase
    case college
    case other
}

public struct TeamContext: AthleteScopedRecord, Equatable {
    public var metadata: AthleteScopedMetadata
    public var name: String
    public var organizationType: TeamOrganizationType
    public var coachName: String?

    public init(
        id: UUID = UUID(),
        athleteID: UUID,
        name: String,
        organizationType: TeamOrganizationType,
        coachName: String? = nil,
        createdAt: Date = Date(),
        source: RecordSource = .iphone
    ) {
        self.metadata = AthleteScopedMetadata(
            id: id,
            athleteID: athleteID,
            createdAt: createdAt,
            updatedAt: createdAt,
            source: source
        )
        self.name = name
        self.organizationType = organizationType
        self.coachName = coachName
    }
}

public struct Season: AthleteScopedRecord, Equatable {
    public var metadata: AthleteScopedMetadata
    public var label: String
    public var startDate: Date
    public var endDate: Date?
    public var teamContextID: UUID?
    public var leagueAge: Int
    public var rulePolicyID: String?

    public init(
        id: UUID = UUID(),
        athleteID: UUID,
        label: String,
        startDate: Date,
        endDate: Date? = nil,
        teamContextID: UUID? = nil,
        leagueAge: Int,
        rulePolicyID: String? = nil,
        source: RecordSource = .iphone
    ) {
        self.metadata = AthleteScopedMetadata(
            id: id,
            athleteID: athleteID,
            createdAt: startDate,
            updatedAt: startDate,
            source: source
        )
        self.label = label
        self.startDate = startDate
        self.endDate = endDate
        self.teamContextID = teamContextID
        self.leagueAge = leagueAge
        self.rulePolicyID = rulePolicyID
    }
}

public enum ThrowingSessionType: String, Codable, CaseIterable, Sendable {
    case game
    case bullpen
    case practice
    case lesson
    case longToss
    case showcase
    case other
}

public enum ThrowingSessionStatus: String, Codable, CaseIterable, Sendable {
    case planned
    case active
    case completed
    case synced
}

public struct ThrowingSession: AthleteScopedRecord, Equatable {
    public var metadata: AthleteScopedMetadata
    public var type: ThrowingSessionType
    public var title: String
    public var startedAt: Date
    public var endedAt: Date?
    public var seasonID: UUID?
    public var teamContextID: UUID?
    public var status: ThrowingSessionStatus
    public var subjectiveArmStatus: SubjectiveArmStatus?
    public var note: String?

    public init(
        id: UUID = UUID(),
        athleteID: UUID,
        type: ThrowingSessionType,
        title: String,
        startedAt: Date = Date(),
        endedAt: Date? = nil,
        seasonID: UUID? = nil,
        teamContextID: UUID? = nil,
        status: ThrowingSessionStatus = .completed,
        subjectiveArmStatus: SubjectiveArmStatus? = nil,
        note: String? = nil,
        source: RecordSource = .iphone
    ) {
        self.metadata = AthleteScopedMetadata(
            id: id,
            athleteID: athleteID,
            createdAt: startedAt,
            updatedAt: endedAt ?? startedAt,
            source: source
        )
        self.type = type
        self.title = title
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.seasonID = seasonID
        self.teamContextID = teamContextID
        self.status = status
        self.subjectiveArmStatus = subjectiveArmStatus
        self.note = note
    }
}

public enum SubjectiveArmStatus: String, Codable, CaseIterable, Sendable {
    case normal
    case tired
    case sore
    case painReported
}

public enum ThrowingEventCategory: String, Codable, CaseIterable, Sendable {
    case gamePitch
    case bullpenPitch
    case warmupThrow
    case longToss
    case lessonThrow
    case otherThrow

    public var isOfficialPitch: Bool {
        self == .gamePitch
    }
}

public struct ThrowingEvent: AthleteScopedRecord, Equatable {
    public var metadata: AthleteScopedMetadata
    public var sessionID: UUID
    public var category: ThrowingEventCategory
    public var count: Int
    public var occurredAt: Date
    public var note: String?

    public init(
        id: UUID = UUID(),
        athleteID: UUID,
        sessionID: UUID,
        category: ThrowingEventCategory,
        count: Int,
        occurredAt: Date = Date(),
        note: String? = nil,
        source: RecordSource = .iphone
    ) {
        self.metadata = AthleteScopedMetadata(
            id: id,
            athleteID: athleteID,
            createdAt: occurredAt,
            updatedAt: occurredAt,
            source: source
        )
        self.sessionID = sessionID
        self.category = category
        self.count = count
        self.occurredAt = occurredAt
        self.note = note
    }
}

public enum PitchMarkerSource: String, Codable, CaseIterable, Sendable {
    case manual
    case watchButton
    case motionCandidate
    case videoDetected
}

public struct PitchMarker: AthleteScopedRecord, Equatable {
    public var metadata: AthleteScopedMetadata
    public var sessionID: UUID
    public var sequenceNumber: Int
    public var timestamp: Date
    public var secondsFromSessionStart: TimeInterval?
    public var source: PitchMarkerSource
    public var confidence: Double?

    public init(
        id: UUID = UUID(),
        athleteID: UUID,
        sessionID: UUID,
        sequenceNumber: Int,
        timestamp: Date = Date(),
        secondsFromSessionStart: TimeInterval? = nil,
        source: PitchMarkerSource,
        confidence: Double? = nil
    ) {
        self.metadata = AthleteScopedMetadata(
            id: id,
            athleteID: athleteID,
            createdAt: timestamp,
            updatedAt: timestamp,
            source: source == .watchButton ? .watch : .iphone
        )
        self.sessionID = sessionID
        self.sequenceNumber = sequenceNumber
        self.timestamp = timestamp
        self.secondsFromSessionStart = secondsFromSessionStart
        self.source = source
        self.confidence = confidence
    }
}

public struct RestRulePolicy: Identifiable, Codable, Equatable, Sendable {
    public var id: String
    public var name: String
    public var version: String
    public var effectiveDate: Date
    public var schemaVersion: Int
    public var dailyPitchLimits: [Int: Int]
    public var restThresholds14AndUnder: [RestThreshold]
    public var restThresholds15AndOlder: [RestThreshold]
    public var prohibitsThreeConsecutiveDays: Bool

    public init(
        id: String,
        name: String,
        version: String,
        effectiveDate: Date,
        schemaVersion: Int = PitcherSchema.currentVersion,
        dailyPitchLimits: [Int: Int],
        restThresholds14AndUnder: [RestThreshold],
        restThresholds15AndOlder: [RestThreshold],
        prohibitsThreeConsecutiveDays: Bool
    ) {
        self.id = id
        self.name = name
        self.version = version
        self.effectiveDate = effectiveDate
        self.schemaVersion = schemaVersion
        self.dailyPitchLimits = dailyPitchLimits
        self.restThresholds14AndUnder = restThresholds14AndUnder
        self.restThresholds15AndOlder = restThresholds15AndOlder
        self.prohibitsThreeConsecutiveDays = prohibitsThreeConsecutiveDays
    }
}

public struct RestThreshold: Codable, Equatable, Sendable {
    public var minimumPitches: Int
    public var maximumPitches: Int
    public var requiredCalendarDays: Int

    public init(minimumPitches: Int, maximumPitches: Int, requiredCalendarDays: Int) {
        self.minimumPitches = minimumPitches
        self.maximumPitches = maximumPitches
        self.requiredCalendarDays = requiredCalendarDays
    }

    public func contains(_ pitchCount: Int) -> Bool {
        minimumPitches...maximumPitches ~= pitchCount
    }
}

public enum RestStatus: String, Codable, CaseIterable, Sendable {
    case normal
    case information
    case review
    case blocked
}

public struct RestRequirement: AthleteScopedRecord, Equatable {
    public var metadata: AthleteScopedMetadata
    public var asOfDate: Date
    public var calendarDaysRequired: Int
    public var dailyPitchLimit: Int
    public var officialPitchesToday: Int
    public var status: RestStatus
    public var reason: String
    public var warnings: [String]

    public init(
        id: UUID = UUID(),
        athleteID: UUID,
        asOfDate: Date,
        calendarDaysRequired: Int,
        dailyPitchLimit: Int,
        officialPitchesToday: Int,
        status: RestStatus,
        reason: String,
        warnings: [String] = [],
        source: RecordSource = .iphone
    ) {
        self.metadata = AthleteScopedMetadata(
            id: id,
            athleteID: athleteID,
            createdAt: asOfDate,
            updatedAt: asOfDate,
            source: source
        )
        self.asOfDate = asOfDate
        self.calendarDaysRequired = calendarDaysRequired
        self.dailyPitchLimit = dailyPitchLimit
        self.officialPitchesToday = officialPitchesToday
        self.status = status
        self.reason = reason
        self.warnings = warnings
    }
}

public enum VideoCapturePreset: String, Codable, CaseIterable, Sendable {
    case openSide
    case rear
    case unknown
}

public enum MediaUploadState: String, Codable, CaseIterable, Sendable {
    case localOnly
    case uploadRequested
    case uploaded
    case failed
}

public struct VideoAsset: AthleteScopedRecord, Equatable {
    public var metadata: AthleteScopedMetadata
    public var sessionID: UUID
    public var localIdentifier: String?
    public var remoteObjectKey: String?
    public var durationSeconds: Double?
    public var capturePreset: VideoCapturePreset
    public var uploadState: MediaUploadState

    public init(
        id: UUID = UUID(),
        athleteID: UUID,
        sessionID: UUID,
        localIdentifier: String? = nil,
        remoteObjectKey: String? = nil,
        durationSeconds: Double? = nil,
        capturePreset: VideoCapturePreset,
        uploadState: MediaUploadState = .localOnly,
        createdAt: Date = Date(),
        source: RecordSource = .iphone
    ) {
        self.metadata = AthleteScopedMetadata(
            id: id,
            athleteID: athleteID,
            createdAt: createdAt,
            updatedAt: createdAt,
            source: source
        )
        self.sessionID = sessionID
        self.localIdentifier = localIdentifier
        self.remoteObjectKey = remoteObjectKey
        self.durationSeconds = durationSeconds
        self.capturePreset = capturePreset
        self.uploadState = uploadState
    }
}

public struct CaptureGeometry: Codable, Equatable, Sendable {
    public var preset: VideoCapturePreset
    public var cameraPositionDescription: String
    public var frameWidth: Int?
    public var frameHeight: Int?

    public init(
        preset: VideoCapturePreset,
        cameraPositionDescription: String,
        frameWidth: Int? = nil,
        frameHeight: Int? = nil
    ) {
        self.preset = preset
        self.cameraPositionDescription = cameraPositionDescription
        self.frameWidth = frameWidth
        self.frameHeight = frameHeight
    }
}

public enum MechanicalObservationKind: String, Codable, CaseIterable, Sendable {
    case bodyLandmarks2D
    case releasePointProxy
    case trunkOrientationProxy
    case strideAlignmentProxy
    case timingProxy
}

public struct MechanicalMetric: Codable, Equatable, Sendable {
    public var name: String
    public var value: Double
    public var unit: String
    public var confidence: Double

    public init(name: String, value: Double, unit: String, confidence: Double) {
        self.name = name
        self.value = value
        self.unit = unit
        self.confidence = confidence
    }
}

public struct MechanicalObservation: AthleteScopedRecord, Equatable {
    public var metadata: AthleteScopedMetadata
    public var sessionID: UUID
    public var pitchMarkerID: UUID?
    public var observedAt: Date
    public var kind: MechanicalObservationKind
    public var metrics: [MechanicalMetric]
    public var captureGeometry: CaptureGeometry
    public var modelVersion: String
    public var confidence: Double
    public var sourceVideoID: UUID?

    public init(
        id: UUID = UUID(),
        athleteID: UUID,
        sessionID: UUID,
        pitchMarkerID: UUID? = nil,
        observedAt: Date = Date(),
        kind: MechanicalObservationKind,
        metrics: [MechanicalMetric],
        captureGeometry: CaptureGeometry,
        modelVersion: String,
        confidence: Double,
        sourceVideoID: UUID? = nil,
        source: RecordSource = .iphone
    ) {
        self.metadata = AthleteScopedMetadata(
            id: id,
            athleteID: athleteID,
            createdAt: observedAt,
            updatedAt: observedAt,
            source: source,
            provenance: RecordProvenance(algorithmVersion: modelVersion)
        )
        self.sessionID = sessionID
        self.pitchMarkerID = pitchMarkerID
        self.observedAt = observedAt
        self.kind = kind
        self.metrics = metrics
        self.captureGeometry = captureGeometry
        self.modelVersion = modelVersion
        self.confidence = confidence
        self.sourceVideoID = sourceVideoID
    }
}

public enum WarningSeverity: String, Codable, CaseIterable, Sendable {
    case green
    case blue
    case yellow
    case orange
    case red
}

public struct WarningNotice: AthleteScopedRecord, Equatable {
    public var metadata: AthleteScopedMetadata
    public var severity: WarningSeverity
    public var title: String
    public var explanation: String
    public var factors: [String]
    public var generatedAt: Date

    public init(
        id: UUID = UUID(),
        athleteID: UUID,
        severity: WarningSeverity,
        title: String,
        explanation: String,
        factors: [String],
        generatedAt: Date = Date(),
        source: RecordSource = .iphone
    ) {
        self.metadata = AthleteScopedMetadata(
            id: id,
            athleteID: athleteID,
            createdAt: generatedAt,
            updatedAt: generatedAt,
            source: source
        )
        self.severity = severity
        self.title = title
        self.explanation = explanation
        self.factors = factors
        self.generatedAt = generatedAt
    }
}

public enum SyncOperation: String, Codable, CaseIterable, Sendable {
    case upsert
    case delete
}

public struct SyncRecord: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var recordType: String
    public var recordID: UUID
    public var operation: SyncOperation
    public var encodedPayload: Data?
    public var checksum: String

    public init(
        id: UUID = UUID(),
        recordType: String,
        recordID: UUID,
        operation: SyncOperation,
        encodedPayload: Data?,
        checksum: String
    ) {
        self.id = id
        self.recordType = recordType
        self.recordID = recordID
        self.operation = operation
        self.encodedPayload = encodedPayload
        self.checksum = checksum
    }
}

public struct SyncEnvelope: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var athleteID: UUID
    public var createdAt: Date
    public var source: RecordSource
    public var device: DeviceDescriptor?
    public var schemaVersion: Int
    public var sequence: Int
    public var records: [SyncRecord]

    public init(
        id: UUID = UUID(),
        athleteID: UUID,
        createdAt: Date = Date(),
        source: RecordSource,
        device: DeviceDescriptor? = nil,
        schemaVersion: Int = PitcherSchema.currentVersion,
        sequence: Int,
        records: [SyncRecord]
    ) {
        self.id = id
        self.athleteID = athleteID
        self.createdAt = createdAt
        self.source = source
        self.device = device
        self.schemaVersion = schemaVersion
        self.sequence = sequence
        self.records = records
    }
}

public enum JournalSyncState: String, Codable, CaseIterable, Sendable {
    case localOnly
    case pending
    case synced
    case failed
}

public struct PitchingSessionJournal: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var athleteID: UUID
    public var device: DeviceDescriptor
    public var startedAt: Date
    public var endedAt: Date?
    public var pitchMarkers: [PitchMarker]
    public var motionCandidateCount: Int
    public var syncState: JournalSyncState
    public var schemaVersion: Int

    public init(
        id: UUID = UUID(),
        athleteID: UUID,
        device: DeviceDescriptor,
        startedAt: Date = Date(),
        endedAt: Date? = nil,
        pitchMarkers: [PitchMarker] = [],
        motionCandidateCount: Int = 0,
        syncState: JournalSyncState = .localOnly,
        schemaVersion: Int = PitcherSchema.currentVersion
    ) {
        self.id = id
        self.athleteID = athleteID
        self.device = device
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.pitchMarkers = pitchMarkers
        self.motionCandidateCount = motionCandidateCount
        self.syncState = syncState
        self.schemaVersion = schemaVersion
    }

    public var pitchCount: Int {
        pitchMarkers.count
    }
}

public enum AuditEventType: String, Codable, CaseIterable, Sendable {
    case accountCreated
    case parentalConsentCaptured
    case athleteCreated
    case athleteDeleted
    case recordSynced
    case mediaUploadRequested
    case mediaUploadCompleted
    case watchPaired
    case accessGranted
    case accessRevoked
    case exportGenerated
}

public struct AuditEvent: AthleteScopedRecord, Equatable {
    public var metadata: AthleteScopedMetadata
    public var actorAccountID: UUID?
    public var type: AuditEventType
    public var happenedAt: Date
    public var details: [String: String]

    public init(
        id: UUID = UUID(),
        athleteID: UUID,
        actorAccountID: UUID? = nil,
        type: AuditEventType,
        happenedAt: Date = Date(),
        details: [String: String] = [:],
        source: RecordSource = .backend
    ) {
        self.metadata = AthleteScopedMetadata(
            id: id,
            athleteID: athleteID,
            createdAt: happenedAt,
            updatedAt: happenedAt,
            source: source
        )
        self.actorAccountID = actorAccountID
        self.type = type
        self.happenedAt = happenedAt
        self.details = details
    }
}

public struct PassportManifest: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var athleteID: UUID
    public var generatedAt: Date
    public var archiveVersion: String
    public var schemaVersion: Int
    public var counts: PassportCounts
    public var sections: [String]

    public init(
        id: UUID = UUID(),
        athleteID: UUID,
        generatedAt: Date = Date(),
        archiveVersion: String = PitcherSchema.archiveVersion,
        schemaVersion: Int = PitcherSchema.currentVersion,
        counts: PassportCounts,
        sections: [String]
    ) {
        self.id = id
        self.athleteID = athleteID
        self.generatedAt = generatedAt
        self.archiveVersion = archiveVersion
        self.schemaVersion = schemaVersion
        self.counts = counts
        self.sections = sections
    }
}

public struct PassportCounts: Codable, Equatable, Sendable {
    public var sessions: Int
    public var recordedPitches: Int
    public var videoSessions: Int
    public var seasons: Int
    public var warnings: Int

    public init(
        sessions: Int,
        recordedPitches: Int,
        videoSessions: Int,
        seasons: Int,
        warnings: Int
    ) {
        self.sessions = sessions
        self.recordedPitches = recordedPitches
        self.videoSessions = videoSessions
        self.seasons = seasons
        self.warnings = warnings
    }
}
