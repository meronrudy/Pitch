#if os(iOS)
import Foundation
import CryptoKit
import SwiftData
import UIKit

@MainActor
final class PitcherAppModel: ObservableObject {
    @Published var recordSheetPresented = false
    @Published var videoSheetPresented = false
    @Published var athleteSheetPresented = false
    @Published var vaultSheetPresented = false
    @Published var vaultBaseURLString = ""
    @Published var vaultBearerToken = ""
    @Published private(set) var watchPairingCode = ""
    @Published private(set) var syncStatus = "Vault not configured"
    @Published private(set) var latestObservationMessage = "No video observations yet."

    private let stateStore = PitcherStateStore()
    private let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }()

    func bootstrap() {
        vaultBaseURLString = stateStore.string(for: .vaultBaseURL) ?? ""
        vaultBearerToken = stateStore.string(for: .vaultBearerToken) ?? ""
        if vaultBaseURLString.isEmpty {
            syncStatus = "Vault not configured"
        } else if vaultBearerToken.isEmpty {
            syncStatus = "Vault configured; authenticate parent"
        } else {
            syncStatus = "Vault ready"
        }
    }

    func createAthlete(
        context: ModelContext,
        givenName: String,
        familyName: String,
        dateOfBirth: Date,
        handedness: ThrowingHandedness,
        consentCapturedAt: Date?
    ) {
        let guardianID = stateStore.uuid(for: .guardianAccountID) ?? UUID()
        stateStore.setUUID(guardianID, for: .guardianAccountID)
        let athlete = LocalAthleteMirror(
            id: UUID(),
            guardianAccountID: guardianID,
            givenName: givenName.trimmingCharacters(in: .whitespacesAndNewlines),
            familyName: familyName.trimmingCharacters(in: .whitespacesAndNewlines),
            dateOfBirth: dateOfBirth,
            handednessRaw: handedness.rawValue,
            consentCapturedAt: consentCapturedAt
        )
        context.insert(athlete)
        stateStore.setUUID(athlete.id, for: .activeAthleteID)
        try? context.save()
        stateStore.setInteger(stateStore.integer(for: .pendingSyncCount) + 1, for: .pendingSyncCount)
    }

    func createSession(
        context: ModelContext,
        athlete: LocalAthleteMirror,
        type: ThrowingSessionType,
        category: ThrowingEventCategory,
        count: Int,
        title: String
    ) {
        let now = Date()
        let session = LocalThrowingSessionMirror(
            athleteID: athlete.id,
            typeRaw: type.rawValue,
            title: title.isEmpty ? type.rawValue.capitalized : title,
            startedAt: now,
            endedAt: now,
            statusRaw: ThrowingSessionStatus.completed.rawValue
        )
        context.insert(session)
        context.insert(
            LocalThrowingEventMirror(
                athleteID: athlete.id,
                sessionID: session.id,
                categoryRaw: category.rawValue,
                count: max(0, count),
                occurredAt: now
            )
        )
        try? context.save()
        stateStore.setInteger(stateStore.integer(for: .pendingSyncCount) + 1, for: .pendingSyncCount)
    }

    func attachVideo(
        context: ModelContext,
        athlete: LocalAthleteMirror,
        session: LocalThrowingSessionMirror?,
        videoURL: URL,
        preset: VideoCapturePreset
    ) async {
        let targetSession = session ?? LocalThrowingSessionMirror(
            athleteID: athlete.id,
            typeRaw: ThrowingSessionType.bullpen.rawValue,
            title: "Video Capture",
            startedAt: Date(),
            endedAt: Date(),
            statusRaw: ThrowingSessionStatus.completed.rawValue
        )
        if session == nil {
            context.insert(targetSession)
        }

        let asset = LocalVideoAssetMirror(
            athleteID: athlete.id,
            sessionID: targetSession.id,
            localIdentifier: videoURL.absoluteString,
            capturePresetRaw: preset.rawValue,
            uploadStateRaw: MediaUploadState.localOnly.rawValue
        )
        context.insert(asset)

        do {
            let observations = try PitcherVisionAnalyzer.observations(
                athleteID: athlete.id,
                sessionID: targetSession.id,
                videoAssetID: asset.id,
                videoURL: videoURL,
                preset: preset
            )
            observations.forEach { observation in
                context.insert(LocalMechanicalObservationMirror(observation: observation))
            }
            latestObservationMessage = observations.isEmpty
                ? "Video stored. No high-confidence body pose was found."
                : "Video stored. \(observations.count) mechanical observation saved for review."
        } catch {
            latestObservationMessage = "Video stored. Mechanical observation was unavailable for this clip."
        }

        try? context.save()
        stateStore.setInteger(stateStore.integer(for: .pendingSyncCount) + 1, for: .pendingSyncCount)
    }

    func updateVaultBaseURL(_ value: String) {
        vaultBaseURLString = value.trimmingCharacters(in: .whitespacesAndNewlines)
        stateStore.setString(vaultBaseURLString, for: .vaultBaseURL)
        syncStatus = vaultBaseURLString.isEmpty ? "Vault not configured" : "Vault configured"
    }

    func updateVaultBearerToken(_ value: String) {
        vaultBearerToken = value.trimmingCharacters(in: .whitespacesAndNewlines)
        stateStore.setString(vaultBearerToken, for: .vaultBearerToken)
    }

    func authenticateVault() async {
        guard let client = vaultClient(includeToken: false) else {
            syncStatus = "Enter a vault URL first"
            return
        }
        do {
            let deviceID = UIDevice.current.identifierForVendor?.uuidString ?? UUID().uuidString
            let auth = try await client.authenticateWithApple(
                identityToken: "local-parent-\(deviceID)",
                email: nil,
                displayName: UIDevice.current.name
            )
            stateStore.setUUID(auth.accountID, for: .guardianAccountID)
            updateVaultBearerToken(auth.bearerToken)
            syncStatus = "Parent authenticated"
        } catch {
            syncStatus = "Vault auth failed"
        }
    }

    func syncToVault(
        context: ModelContext,
        athlete: LocalAthleteMirror,
        sessions: [LocalThrowingSessionMirror],
        events: [LocalThrowingEventMirror],
        videos: [LocalVideoAssetMirror],
        observations: [LocalMechanicalObservationMirror]
    ) async {
        guard !vaultBaseURLString.isEmpty else {
            syncStatus = "Enter a vault URL first"
            return
        }
        if vaultBearerToken.isEmpty {
            await authenticateVault()
        }
        guard let client = vaultClient(includeToken: true) else {
            syncStatus = "Vault not configured"
            return
        }

        do {
            let remoteAthlete = try await client.createAthlete(athlete.sharedProfile())
            athlete.vaultCreatedAt = Date()
            athlete.guardianAccountID = stateStore.uuid(for: .guardianAccountID) ?? athlete.guardianAccountID
            try await upsertSessions(
                client: client,
                athlete: athlete,
                sessions: sessions
            )
            try await prepareMediaUploads(
                client: client,
                athlete: athlete,
                videos: videos
            )

            let envelope = try syncEnvelope(
                athlete: athlete,
                sessions: sessions,
                events: events,
                videos: videos,
                observations: observations
            )
            let response = try await client.postSync(envelope)
            let now = Date()
            athlete.lastSyncedAt = now
            sessions.filter { $0.athleteID == athlete.id }.forEach { $0.lastSyncedAt = now }
            events.filter { $0.athleteID == athlete.id }.forEach { $0.lastSyncedAt = now }
            videos.filter { $0.athleteID == athlete.id }.forEach { $0.lastSyncedAt = now }
            observations.filter { $0.athleteID == athlete.id }.forEach { $0.lastSyncedAt = now }
            try? context.save()
            stateStore.setString(response.cursor, for: .latestSyncCursor)
            stateStore.setInteger(0, for: .pendingSyncCount)
            syncStatus = "Synced \(response.accepted) records for \(remoteAthlete.givenName)"
        } catch {
            syncStatus = "Sync failed"
        }
    }

    func createWatchPairingCode(for athlete: LocalAthleteMirror) async {
        guard !vaultBaseURLString.isEmpty else {
            syncStatus = "Enter a vault URL first"
            return
        }
        if vaultBearerToken.isEmpty {
            await authenticateVault()
        }
        guard let client = vaultClient(includeToken: true) else {
            syncStatus = "Vault not configured"
            return
        }
        let code = String(format: "%06d", Int.random(in: 0...999_999))
        do {
            _ = try await client.createAthlete(athlete.sharedProfile())
            _ = try await client.pairDevice(
                athleteID: athlete.id,
                pairingCode: code,
                deviceName: "Pending Watch"
            )
            watchPairingCode = code
            syncStatus = "Watch pairing code ready"
        } catch {
            syncStatus = "Watch pairing failed"
        }
    }

    private func upsertSessions(
        client: PitcherVaultClient,
        athlete: LocalAthleteMirror,
        sessions: [LocalThrowingSessionMirror]
    ) async throws {
        for session in sessions where session.athleteID == athlete.id {
            _ = try await client.createSession(session.sharedSession())
        }
    }

    private func prepareMediaUploads(
        client: PitcherVaultClient,
        athlete: LocalAthleteMirror,
        videos: [LocalVideoAssetMirror]
    ) async throws {
        for video in videos where video.athleteID == athlete.id && video.remoteObjectKey == nil {
            let localURL = video.localIdentifier.flatMap(URL.init(string:))
            let filename = localURL?.lastPathComponent.isEmpty == false ? localURL!.lastPathComponent : "\(video.id.uuidString).mov"
            let byteCount = localURL.flatMap { url -> Int? in
                guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.path),
                      let size = attributes[.size] as? NSNumber else {
                    return nil
                }
                return size.intValue
            }
            let upload = try await client.requestMediaUpload(
                VaultMediaUploadRequest(
                    athleteID: video.athleteID,
                    sessionID: video.sessionID,
                    filename: filename,
                    contentType: "video/quicktime",
                    byteCount: byteCount
                )
            )
            video.remoteObjectKey = upload.objectKey
            video.uploadStateRaw = MediaUploadState.uploadRequested.rawValue
        }
    }

    private func vaultClient(includeToken: Bool) -> PitcherVaultClient? {
        let trimmedURL = vaultBaseURLString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let baseURL = URL(string: trimmedURL), !trimmedURL.isEmpty else {
            return nil
        }
        let token = includeToken ? vaultBearerToken.trimmingCharacters(in: .whitespacesAndNewlines) : ""
        return PitcherVaultClient(
            configuration: VaultConfiguration(
                baseURL: baseURL,
                bearerToken: token.isEmpty ? nil : token
            )
        )
    }

    private func syncEnvelope(
        athlete: LocalAthleteMirror,
        sessions: [LocalThrowingSessionMirror],
        events: [LocalThrowingEventMirror],
        videos: [LocalVideoAssetMirror],
        observations: [LocalMechanicalObservationMirror]
    ) throws -> SyncEnvelope {
        var records: [SyncRecord] = []
        records.append(try syncRecord(recordType: "AthleteProfile", recordID: athlete.id, payload: athlete.sharedProfile()))
        for session in sessions where session.athleteID == athlete.id {
            records.append(try syncRecord(recordType: "ThrowingSession", recordID: session.id, payload: session.sharedSession()))
        }
        for event in events where event.athleteID == athlete.id {
            records.append(try syncRecord(recordType: "ThrowingEvent", recordID: event.id, payload: event.sharedEvent()))
        }
        for video in videos where video.athleteID == athlete.id {
            records.append(try syncRecord(recordType: "VideoAsset", recordID: video.id, payload: video.sharedVideo()))
        }
        for observation in observations where observation.athleteID == athlete.id {
            records.append(try syncRecord(recordType: "MechanicalObservation", recordID: observation.id, payload: observation.syncSnapshot()))
        }

        let sequence = stateStore.integer(for: .syncSequence) + 1
        stateStore.setInteger(sequence, for: .syncSequence)
        return SyncEnvelope(
            athleteID: athlete.id,
            source: .iphone,
            device: DeviceDescriptor(
                name: UIDevice.current.name,
                platform: .iphone,
                systemVersion: UIDevice.current.systemVersion,
                appVersion: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
            ),
            sequence: sequence,
            records: records
        )
    }

    private func syncRecord<Payload: Encodable>(
        recordType: String,
        recordID: UUID,
        payload: Payload
    ) throws -> SyncRecord {
        let data = try encoder.encode(payload)
        return SyncRecord(
            recordType: recordType,
            recordID: recordID,
            operation: .upsert,
            encodedPayload: data,
            checksum: checksum(for: data)
        )
    }

    private func checksum(for data: Data) -> String {
        SHA256.hash(data: data)
            .map { String(format: "%02x", $0) }
            .joined()
    }

    func saveVaultSettings(baseURL: String, bearerToken: String) {
        updateVaultBaseURL(baseURL)
        updateVaultBearerToken(bearerToken)
    }
}
#endif
