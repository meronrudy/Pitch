#if os(watchOS)
import Foundation
import WatchConnectivity

@MainActor
final class WatchConnectivityBridge: NSObject, ObservableObject {
    @Published private(set) var activationStateDescription = "Inactive"
    @Published private(set) var isReachable = false

    private let encoder = JSONEncoder()
    private let session: WCSession? = WCSession.isSupported() ? WCSession.default : nil

    override init() {
        super.init()
        encoder.dateEncodingStrategy = .iso8601
        session?.delegate = self
    }

    func activate() {
        session?.activate()
    }

    func relay(journal: PitchingSessionJournal) {
        guard let session, let data = try? encoder.encode(journal) else {
            return
        }
        if session.isReachable {
            session.sendMessageData(data, replyHandler: nil, errorHandler: nil)
        } else {
            session.transferUserInfo(["journal": data])
        }
    }
}

extension WatchConnectivityBridge: WCSessionDelegate {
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
}
#endif
