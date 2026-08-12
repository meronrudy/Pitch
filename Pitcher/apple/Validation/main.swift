import Foundation
import PitcherShared

private func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
    if !condition() {
        fputs("Validation failed: \(message)\n", stderr)
        exit(1)
    }
}

let calendar = Calendar(identifier: .gregorian)
let athleteID = UUID()
let guardianID = UUID()
let dateOfBirth = ISO8601DateFormatter().date(from: "2017-05-01T00:00:00Z")!
let sessionDate = ISO8601DateFormatter().date(from: "2026-04-10T18:00:00Z")!

let athlete = AthleteProfile(
    id: athleteID,
    givenName: "Meron",
    familyName: "Jr.",
    dateOfBirth: dateOfBirth,
    handedness: .right,
    guardianAccountID: guardianID,
    consentCapturedAt: sessionDate
)
expect(athlete.leagueAge(forSeasonYear: 2026, calendar: calendar) == 9, "League age should use August 31 cutoff")

let session = ThrowingSession(
    athleteID: athleteID,
    type: .game,
    title: "Little League",
    startedAt: sessionDate
)
let game = ThrowingEvent(
    athleteID: athleteID,
    sessionID: session.id,
    category: .gamePitch,
    count: 48,
    occurredAt: sessionDate
)
let bullpen = ThrowingEvent(
    athleteID: athleteID,
    sessionID: session.id,
    category: .bullpenPitch,
    count: 17,
    occurredAt: sessionDate
)
let warmup = ThrowingEvent(
    athleteID: athleteID,
    sessionID: session.id,
    category: .warmupThrow,
    count: 22,
    occurredAt: sessionDate
)
let summary = ThrowingLedgerSummary(events: [game, bullpen, warmup])
expect(summary.gamePitches == 48, "Game pitches must remain separate")
expect(summary.bullpenPitches == 17, "Bullpen pitches must remain separate")
expect(summary.recordedThrowingEvents == 87, "Ledger may total recorded throwing without equating throws to official pitches")

let rest = RestRuleCalculator.requirement(
    athleteID: athleteID,
    leagueAge: 9,
    events: [game, bullpen, warmup],
    asOfDate: sessionDate,
    calendar: calendar
)
expect(rest.dailyPitchLimit == 75, "League age 9 daily limit should be 75")
expect(rest.calendarDaysRequired == 2, "48 game pitches for age 14-and-under should require 2 calendar days")

let ageElevenLimit = RestRuleCalculator.dailyPitchLimit(for: 11)
expect(ageElevenLimit == 85, "League age 11 daily limit should be 85")
let ageFifteenEvent = ThrowingEvent(
    athleteID: athleteID,
    sessionID: session.id,
    category: .gamePitch,
    count: 61,
    occurredAt: sessionDate
)
let ageFifteenRest = RestRuleCalculator.requirement(
    athleteID: athleteID,
    leagueAge: 15,
    events: [ageFifteenEvent],
    asOfDate: sessionDate,
    calendar: calendar
)
expect(ageFifteenRest.calendarDaysRequired == 3, "61 game pitches for age 15+ should require 3 calendar days")

let yesterday = calendar.date(byAdding: .day, value: -1, to: sessionDate)!
let twoDaysAgo = calendar.date(byAdding: .day, value: -2, to: sessionDate)!
let consecutive = [
    game,
    ThrowingEvent(athleteID: athleteID, sessionID: session.id, category: .gamePitch, count: 12, occurredAt: yesterday),
    ThrowingEvent(athleteID: athleteID, sessionID: session.id, category: .gamePitch, count: 10, occurredAt: twoDaysAgo)
]
let consecutiveRest = RestRuleCalculator.requirement(
    athleteID: athleteID,
    leagueAge: 9,
    events: consecutive,
    asOfDate: sessionDate,
    calendar: calendar
)
expect(consecutiveRest.status == .blocked, "Three consecutive game-pitch days should block")

let encoder = JSONEncoder()
encoder.dateEncodingStrategy = .iso8601
let decoder = JSONDecoder()
decoder.dateDecodingStrategy = .iso8601
let athleteData = try encoder.encode(athlete)
let decodedAthlete = try decoder.decode(AthleteProfile.self, from: athleteData)
expect(decodedAthlete.id == athlete.id, "Athlete profile should survive JSON round trip")

let record = SyncRecord(
    recordType: "ThrowingEvent",
    recordID: game.id,
    operation: .upsert,
    encodedPayload: try encoder.encode(game),
    checksum: "validation-checksum"
)
let envelope = SyncEnvelope(
    athleteID: athleteID,
    source: .iphone,
    sequence: 1,
    records: [record]
)
let decodedEnvelope = try decoder.decode(SyncEnvelope.self, from: try encoder.encode(envelope))
expect(decodedEnvelope.records.first?.recordID == game.id, "Sync envelope should be idempotent by record ID")

let video = VideoAsset(
    athleteID: athleteID,
    sessionID: session.id,
    capturePreset: .openSide
)
let warning = WarningNotice(
    athleteID: athleteID,
    severity: .orange,
    title: "Review Session",
    explanation: "Mechanical changes appeared late in the session.",
    factors: ["Mechanical change", "Elevated recent workload"]
)
let manifest = PassportArchiveBuilder.manifest(
    athleteID: athleteID,
    sessions: [session],
    events: [game, bullpen, warmup],
    seasons: [
        Season(
            athleteID: athleteID,
            label: "Spring 2026",
            startDate: sessionDate,
            leagueAge: 9,
            rulePolicyID: LittleLeagueRestPolicy.current.id
        )
    ],
    videos: [video],
    warnings: [warning],
    generatedAt: sessionDate
)
expect(manifest.counts.sessions == 1, "Manifest should count sessions")
expect(manifest.counts.recordedPitches == 65, "Manifest recorded pitches should include game and bullpen pitches")
expect(manifest.sections.contains("provenance/"), "Portable archive should reserve provenance")

var journal = PitchingSessionJournal(
    athleteID: athleteID,
    device: DeviceDescriptor(name: "Child Watch", platform: .watch),
    startedAt: sessionDate
)
let marker = PitchMarker(
    athleteID: athleteID,
    sessionID: journal.id,
    sequenceNumber: 1,
    timestamp: sessionDate,
    secondsFromSessionStart: 12,
    source: .watchButton
)
journal.pitchMarkers = [marker]
let watchUpload = WatchSessionUploadRequest(journal: journal)
let watchUploadData = try encoder.encode(watchUpload)
let watchUploadJSON = String(decoding: watchUploadData, as: UTF8.self)
expect(watchUpload.pitchMarkers.first?.id == marker.id, "Watch upload should expose marker ID at the top level")
expect(watchUploadJSON.contains("sequenceNumber"), "Watch upload should encode marker sequence number")

print("Pitcher shared validation passed")
