#if os(iOS)
import Foundation
import WatchConnectivity

@MainActor
final class WatchSyncService: NSObject, ObservableObject {
    @Published private(set) var activationStateDescription = "Inactive"
    @Published private(set) var isReachable = false
    @Published private(set) var latestJournal: PitchingSessionJournal?

    private let decoder = JSONDecoder()
    private let session: WCSession? = WCSession.isSupported() ? WCSession.default : nil

    override init() {
        super.init()
        decoder.dateDecodingStrategy = .iso8601
        session?.delegate = self
        session?.activate()
    }
}

extension WatchSyncService: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        Task { @MainActor in
            self.activationStateDescription = error == nil ? String(describing: activationState) : "Error"
            self.isReachable = session.isReachable
        }
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        Task { @MainActor in
            self.isReachable = session.isReachable
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessageData messageData: Data) {
        Task { @MainActor in
            self.latestJournal = try? self.decoder.decode(PitchingSessionJournal.self, from: messageData)
        }
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }
}
#endif
