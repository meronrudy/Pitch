#if os(watchOS)
import Foundation
import WatchKit

@MainActor
final class WatchAppModel: ObservableObject {
    @Published private(set) var activeJournal: PitchingSessionJournal?
    @Published private(set) var savedJournals: [PitchingSessionJournal] = []
    @Published private(set) var elapsedSeconds = 0
    @Published private(set) var syncStatus = "Local"
    @Published var pairingCode = ""
    @Published var vaultURLString = ""
    @Published private(set) var hasDeviceToken = false

    let bridge = WatchConnectivityBridge()

    private let store = PitchingSessionJournalStore()
    private let stateStore = PitcherStateStore()
    private var timer: Timer?

    func activate() {
        bridge.activate()
        savedJournals = store.load()
        pairingCode = stateStore.string(for: .watchPairingCode) ?? ""
        vaultURLString = stateStore.string(for: .vaultBaseURL) ?? ""
        hasDeviceToken = !(stateStore.string(for: .watchDeviceToken) ?? "").isEmpty
    }

    func startSession() {
        guard activeJournal == nil else { return }
        let athleteID = configuredAthleteID()
        let device = DeviceDescriptor(
            name: WKInterfaceDevice.current().name,
            platform: .watch,
            systemVersion: WKInterfaceDevice.current().systemVersion,
            appVersion: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
        )
        let journal = PitchingSessionJournal(
            athleteID: athleteID,
            device: device,
            syncState: .pending
        )
        activeJournal = journal
        store.upsert(journal)
        savedJournals = store.load()
        elapsedSeconds = 0
        installTimer()
        WKInterfaceDevice.current().play(.start)
    }

    func addPitch() {
        guard var journal = activeJournal else { return }
        let marker = PitchMarker(
            athleteID: journal.athleteID,
            sessionID: journal.id,
            sequenceNumber: journal.pitchMarkers.count + 1,
            timestamp: Date(),
            secondsFromSessionStart: Date().timeIntervalSince(journal.startedAt),
            source: .watchButton
        )
        journal.pitchMarkers.append(marker)
        activeJournal = journal
        store.upsert(journal)
        savedJournals = store.load()
        WKInterfaceDevice.current().play(.click)
    }

    func endSession() {
        guard var journal = activeJournal else { return }
        journal.endedAt = Date()
        journal.syncState = .pending
        activeJournal = nil
        timer?.invalidate()
        timer = nil
        store.upsert(journal)
        savedJournals = store.load()
        bridge.relay(journal: journal)
        WKInterfaceDevice.current().play(.success)
        Task {
            await syncPending()
        }
    }

    func savePairing() {
        stateStore.setString(pairingCode, for: .watchPairingCode)
        stateStore.setString(vaultURLString, for: .vaultBaseURL)
        syncStatus = "Pairing saved"
    }

    func redeemPairingCode() async {
        guard let baseURL = URL(string: vaultURLString), !vaultURLString.isEmpty else {
            syncStatus = "Enter vault URL"
            return
        }
        let code = pairingCode.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !code.isEmpty else {
            syncStatus = "Enter pairing code"
            return
        }
        do {
            let client = PitcherVaultClient(configuration: VaultConfiguration(baseURL: baseURL))
            let response = try await client.pairDevice(
                athleteID: nil,
                pairingCode: code,
                deviceName: WKInterfaceDevice.current().name
            )
            stateStore.setUUID(response.athleteID, for: .activeAthleteID)
            stateStore.setString(response.deviceToken, for: .watchDeviceToken)
            hasDeviceToken = true
            syncStatus = "Watch paired"
        } catch {
            syncStatus = "Pairing failed"
        }
    }

    func syncPending() async {
        guard let baseURL = URL(string: vaultURLString), !vaultURLString.isEmpty else {
            syncStatus = "Pending local sync"
            return
        }
        if (stateStore.string(for: .watchDeviceToken) ?? "").isEmpty {
            await redeemPairingCode()
        }
        guard let token = stateStore.string(for: .watchDeviceToken), !token.isEmpty else {
            syncStatus = "Pair Watch before sync"
            return
        }
        let client = PitcherVaultClient(configuration: VaultConfiguration(baseURL: baseURL, bearerToken: token))
        var updated = store.load()
        for index in updated.indices where updated[index].syncState != .synced {
            do {
                _ = try await client.postWatchSession(updated[index])
                updated[index].syncState = .synced
                bridge.relay(journal: updated[index])
            } catch {
                updated[index].syncState = .failed
            }
        }
        store.replaceAll(updated)
        savedJournals = updated
        let pending = updated.filter { $0.syncState != .synced }.count
        syncStatus = pending == 0 ? "Synced" : "\(pending) pending"
    }

    private func configuredAthleteID() -> UUID {
        if let athleteID = stateStore.uuid(for: .activeAthleteID) {
            return athleteID
        }
        let athleteID = UUID()
        stateStore.setUUID(athleteID, for: .activeAthleteID)
        return athleteID
    }

    private func installTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, let startedAt = self.activeJournal?.startedAt else { return }
                self.elapsedSeconds = Int(Date().timeIntervalSince(startedAt))
            }
        }
    }
}
#endif
