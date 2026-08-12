import Foundation

public enum PitcherStateKey: String, CaseIterable, Sendable {
    case activeAthleteID
    case guardianAccountID
    case latestSyncCursor
    case pendingSyncCount
    case syncSequence
    case currentSessionID
    case watchPairingCode
    case watchDeviceToken
    case vaultBaseURL
    case vaultBearerToken
}

public final class PitcherStateStore: @unchecked Sendable {
    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func setUUID(_ value: UUID?, for key: PitcherStateKey) {
        defaults.set(value?.uuidString, forKey: key.rawValue)
    }

    public func uuid(for key: PitcherStateKey) -> UUID? {
        defaults.string(forKey: key.rawValue).flatMap(UUID.init(uuidString:))
    }

    public func setString(_ value: String?, for key: PitcherStateKey) {
        defaults.set(value, forKey: key.rawValue)
    }

    public func string(for key: PitcherStateKey) -> String? {
        defaults.string(forKey: key.rawValue)
    }

    public func setInteger(_ value: Int, for key: PitcherStateKey) {
        defaults.set(value, forKey: key.rawValue)
    }

    public func integer(for key: PitcherStateKey) -> Int {
        defaults.integer(forKey: key.rawValue)
    }
}
