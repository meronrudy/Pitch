import Foundation

public struct ThrowingLedgerSummary: Equatable, Sendable {
    public var gamePitches: Int
    public var bullpenPitches: Int
    public var warmupThrows: Int
    public var longTossThrows: Int
    public var lessonThrows: Int
    public var otherThrows: Int

    public init(events: [ThrowingEvent]) {
        gamePitches = events.total(for: .gamePitch)
        bullpenPitches = events.total(for: .bullpenPitch)
        warmupThrows = events.total(for: .warmupThrow)
        longTossThrows = events.total(for: .longToss)
        lessonThrows = events.total(for: .lessonThrow)
        otherThrows = events.total(for: .otherThrow)
    }

    public var recordedThrowingEvents: Int {
        gamePitches + bullpenPitches + warmupThrows + longTossThrows + lessonThrows + otherThrows
    }
}

public extension Array where Element == ThrowingEvent {
    func total(for category: ThrowingEventCategory) -> Int {
        reduce(0) { partial, event in
            event.category == category ? partial + Swift.max(0, event.count) : partial
        }
    }

    func officialPitchTotal(on date: Date, calendar: Calendar = .current) -> Int {
        filter { calendar.isDate($0.occurredAt, inSameDayAs: date) }
            .total(for: .gamePitch)
    }

    func events(for athleteID: UUID) -> [ThrowingEvent] {
        filter { $0.athleteID == athleteID }
    }
}

public enum LittleLeagueRestPolicy {
    public static let current = RestRulePolicy(
        id: "little-league-baseball-regular-season-2026",
        name: "Little League Baseball Regular Season",
        version: "2026.1",
        effectiveDate: Date(timeIntervalSince1970: 1_767_225_600),
        dailyPitchLimits: [
            7: 50,
            8: 50,
            9: 75,
            10: 75,
            11: 85,
            12: 85,
            13: 95,
            14: 95,
            15: 95,
            16: 95,
            17: 105,
            18: 105
        ],
        restThresholds14AndUnder: [
            RestThreshold(minimumPitches: 1, maximumPitches: 20, requiredCalendarDays: 0),
            RestThreshold(minimumPitches: 21, maximumPitches: 35, requiredCalendarDays: 1),
            RestThreshold(minimumPitches: 36, maximumPitches: 50, requiredCalendarDays: 2),
            RestThreshold(minimumPitches: 51, maximumPitches: 65, requiredCalendarDays: 3),
            RestThreshold(minimumPitches: 66, maximumPitches: Int.max, requiredCalendarDays: 4)
        ],
        restThresholds15AndOlder: [
            RestThreshold(minimumPitches: 1, maximumPitches: 30, requiredCalendarDays: 0),
            RestThreshold(minimumPitches: 31, maximumPitches: 45, requiredCalendarDays: 1),
            RestThreshold(minimumPitches: 46, maximumPitches: 60, requiredCalendarDays: 2),
            RestThreshold(minimumPitches: 61, maximumPitches: 75, requiredCalendarDays: 3),
            RestThreshold(minimumPitches: 76, maximumPitches: Int.max, requiredCalendarDays: 4)
        ],
        prohibitsThreeConsecutiveDays: true
    )
}

public enum RestRuleCalculator {
    public static func requirement(
        athleteID: UUID,
        leagueAge: Int,
        events: [ThrowingEvent],
        asOfDate: Date,
        calendar: Calendar = .current,
        policy: RestRulePolicy = LittleLeagueRestPolicy.current
    ) -> RestRequirement {
        let athleteEvents = events.events(for: athleteID)
        let officialPitchesToday = athleteEvents.officialPitchTotal(on: asOfDate, calendar: calendar)
        let dailyLimit = dailyPitchLimit(for: leagueAge, policy: policy)
        let thresholds = leagueAge <= 14 ? policy.restThresholds14AndUnder : policy.restThresholds15AndOlder
        let requiredDays = thresholds.first(where: { $0.contains(officialPitchesToday) })?.requiredCalendarDays ?? 0

        var warnings: [String] = []
        if officialPitchesToday > dailyLimit {
            warnings.append("Recorded game pitches exceed the daily limit for league age \(leagueAge).")
        } else if officialPitchesToday == dailyLimit {
            warnings.append("Recorded game pitches have reached the daily limit for league age \(leagueAge).")
        }

        if policy.prohibitsThreeConsecutiveDays,
           hasPitchedThreeConsecutiveDays(athleteEvents, endingOn: asOfDate, calendar: calendar) {
            warnings.append("Game pitches are recorded on three consecutive days.")
        }

        let status: RestStatus
        if officialPitchesToday > dailyLimit || warnings.contains("Game pitches are recorded on three consecutive days.") {
            status = .blocked
        } else if requiredDays >= 3 {
            status = .review
        } else if officialPitchesToday > 0 {
            status = .information
        } else {
            status = .normal
        }

        return RestRequirement(
            athleteID: athleteID,
            asOfDate: asOfDate,
            calendarDaysRequired: requiredDays,
            dailyPitchLimit: dailyLimit,
            officialPitchesToday: officialPitchesToday,
            status: status,
            reason: reason(
                officialPitchesToday: officialPitchesToday,
                dailyLimit: dailyLimit,
                requiredDays: requiredDays,
                leagueAge: leagueAge
            ),
            warnings: warnings
        )
    }

    public static func dailyPitchLimit(for leagueAge: Int, policy: RestRulePolicy = LittleLeagueRestPolicy.current) -> Int {
        if let exact = policy.dailyPitchLimits[leagueAge] {
            return exact
        }
        if leagueAge < 7 {
            return policy.dailyPitchLimits[7] ?? 50
        }
        return policy.dailyPitchLimits[18] ?? 105
    }

    private static func hasPitchedThreeConsecutiveDays(
        _ events: [ThrowingEvent],
        endingOn date: Date,
        calendar: Calendar
    ) -> Bool {
        (0...2).allSatisfy { daysBack in
            guard let day = calendar.date(byAdding: .day, value: -daysBack, to: date) else {
                return false
            }
            return events.officialPitchTotal(on: day, calendar: calendar) > 0
        }
    }

    private static func reason(
        officialPitchesToday: Int,
        dailyLimit: Int,
        requiredDays: Int,
        leagueAge: Int
    ) -> String {
        if officialPitchesToday == 0 {
            return "No game pitches are recorded today."
        }
        return "\(officialPitchesToday) game pitches recorded today. Current rule profile: \(requiredDays) calendar days rest if applicable. Daily limit for league age \(leagueAge): \(dailyLimit)."
    }
}

public enum PassportArchiveBuilder {
    public static func manifest(
        athleteID: UUID,
        sessions: [ThrowingSession],
        events: [ThrowingEvent],
        seasons: [Season],
        videos: [VideoAsset],
        warnings: [WarningNotice],
        generatedAt: Date = Date()
    ) -> PassportManifest {
        let athleteSessions = sessions.filter { $0.athleteID == athleteID }
        let athleteEvents = events.events(for: athleteID)
        let athleteSeasons = seasons.filter { $0.athleteID == athleteID }
        let athleteVideos = videos.filter { $0.athleteID == athleteID }
        let athleteWarnings = warnings.filter { $0.athleteID == athleteID }
        let recordedPitches = athleteEvents.total(for: .gamePitch) + athleteEvents.total(for: .bullpenPitch)

        return PassportManifest(
            athleteID: athleteID,
            generatedAt: generatedAt,
            counts: PassportCounts(
                sessions: athleteSessions.count,
                recordedPitches: recordedPitches,
                videoSessions: Set(athleteVideos.map(\.sessionID)).count,
                seasons: athleteSeasons.count,
                warnings: athleteWarnings.count
            ),
            sections: [
                "manifest.json",
                "athlete.json",
                "seasons.json",
                "sessions/",
                "workload/",
                "mechanics/",
                "warnings/",
                "videos/",
                "provenance/"
            ]
        )
    }
}
