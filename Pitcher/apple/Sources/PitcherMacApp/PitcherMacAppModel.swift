#if os(macOS)
import Foundation

@MainActor
final class PitcherMacAppModel: ObservableObject {
    @Published private(set) var athlete: AthleteProfile
    @Published private(set) var seasons: [Season]
    @Published private(set) var sessions: [ThrowingSession]
    @Published private(set) var events: [ThrowingEvent]
    @Published private(set) var videos: [VideoAsset]
    @Published private(set) var warnings: [WarningNotice]
    @Published private(set) var manifest: PassportManifest

    init() {
        let guardianID = UUID()
        let athleteID = UUID()
        let dob = Calendar.current.date(from: DateComponents(year: 2017, month: 5, day: 1)) ?? Date()
        let athlete = AthleteProfile(
            id: athleteID,
            givenName: "Meron",
            familyName: "Jr.",
            dateOfBirth: dob,
            handedness: .right,
            guardianAccountID: guardianID,
            consentCapturedAt: Date()
        )
        let seasonStart = Calendar.current.date(from: DateComponents(year: 2026, month: 3, day: 1)) ?? Date()
        let season = Season(
            athleteID: athleteID,
            label: "Spring 2026",
            startDate: seasonStart,
            leagueAge: 9,
            rulePolicyID: LittleLeagueRestPolicy.current.id
        )
        let session = ThrowingSession(
            athleteID: athleteID,
            type: .game,
            title: "Little League Game",
            startedAt: Date()
        )
        let events = [
            ThrowingEvent(athleteID: athleteID, sessionID: session.id, category: .gamePitch, count: 48),
            ThrowingEvent(athleteID: athleteID, sessionID: session.id, category: .warmupThrow, count: 17)
        ]
        let video = VideoAsset(athleteID: athleteID, sessionID: session.id, capturePreset: .openSide)
        let warning = WarningNotice(
            athleteID: athleteID,
            severity: .blue,
            title: "Pitch Count",
            explanation: "Rule-based rest calculation is available for this session.",
            factors: ["48 game pitches"]
        )

        self.athlete = athlete
        self.seasons = [season]
        self.sessions = [session]
        self.events = events
        self.videos = [video]
        self.warnings = [warning]
        self.manifest = PassportArchiveBuilder.manifest(
            athleteID: athleteID,
            sessions: [session],
            events: events,
            seasons: [season],
            videos: [video],
            warnings: [warning]
        )
    }
}
#endif
