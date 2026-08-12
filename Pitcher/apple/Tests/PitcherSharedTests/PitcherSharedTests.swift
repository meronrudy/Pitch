import XCTest
@testable import PitcherShared

final class PitcherSharedTests: XCTestCase {
    func testLedgerKeepsThrowingCategoriesSeparate() {
        let athleteID = UUID()
        let sessionID = UUID()
        let events = [
            ThrowingEvent(athleteID: athleteID, sessionID: sessionID, category: .gamePitch, count: 48),
            ThrowingEvent(athleteID: athleteID, sessionID: sessionID, category: .bullpenPitch, count: 17),
            ThrowingEvent(athleteID: athleteID, sessionID: sessionID, category: .warmupThrow, count: 22)
        ]
        let summary = ThrowingLedgerSummary(events: events)
        XCTAssertEqual(summary.gamePitches, 48)
        XCTAssertEqual(summary.bullpenPitches, 17)
        XCTAssertEqual(summary.warmupThrows, 22)
        XCTAssertEqual(summary.recordedThrowingEvents, 87)
    }

    func testLittleLeagueRestPolicy() {
        let athleteID = UUID()
        let sessionID = UUID()
        let date = Date(timeIntervalSince1970: 1_744_332_000)
        let event = ThrowingEvent(athleteID: athleteID, sessionID: sessionID, category: .gamePitch, count: 64, occurredAt: date)
        let rest = RestRuleCalculator.requirement(athleteID: athleteID, leagueAge: 12, events: [event], asOfDate: date)
        XCTAssertEqual(rest.dailyPitchLimit, 85)
        XCTAssertEqual(rest.calendarDaysRequired, 3)
    }

    func testPassportManifestCountsPitcherHistory() {
        let athleteID = UUID()
        let session = ThrowingSession(athleteID: athleteID, type: .bullpen, title: "Bullpen")
        let event = ThrowingEvent(athleteID: athleteID, sessionID: session.id, category: .bullpenPitch, count: 20)
        let video = VideoAsset(athleteID: athleteID, sessionID: session.id, capturePreset: .rear)
        let manifest = PassportArchiveBuilder.manifest(
            athleteID: athleteID,
            sessions: [session],
            events: [event],
            seasons: [],
            videos: [video],
            warnings: []
        )
        XCTAssertEqual(manifest.counts.sessions, 1)
        XCTAssertEqual(manifest.counts.recordedPitches, 20)
        XCTAssertEqual(manifest.counts.videoSessions, 1)
    }

    func testWatchUploadRequestMapsJournalMarkers() {
        var journal = PitchingSessionJournal(
            athleteID: UUID(),
            device: DeviceDescriptor(name: "Watch", platform: .watch)
        )
        let marker = PitchMarker(
            athleteID: journal.athleteID,
            sessionID: journal.id,
            sequenceNumber: 1,
            source: .watchButton
        )
        journal.pitchMarkers = [marker]

        let upload = WatchSessionUploadRequest(journal: journal)
        XCTAssertEqual(upload.id, journal.id)
        XCTAssertEqual(upload.pitchMarkers.first?.id, marker.id)
        XCTAssertEqual(upload.pitchMarkers.first?.sequenceNumber, 1)
    }
}
