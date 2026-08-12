#if os(watchOS)
import SwiftUI

struct WatchRootView: View {
    @ObservedObject var model: WatchAppModel

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                Text("PITCHING")
                    .font(.headline)
                Text("\(model.activeJournal?.pitchCount ?? 0)")
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                    .monospacedDigit()

                if let journal = model.activeJournal {
                    Text(timeString(model.elapsedSeconds))
                        .font(.title3.monospacedDigit())
                    Button {
                        model.addPitch()
                    } label: {
                        Label("Pitch", systemImage: "plus")
                    }
                    .buttonStyle(.borderedProminent)
                    Button(role: .destructive) {
                        model.endSession()
                    } label: {
                        Label("End", systemImage: "stop.fill")
                    }
                    Text("Session \(journal.startedAt.formatted(date: .omitted, time: .shortened))")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                } else {
                    Button {
                        model.startSession()
                    } label: {
                        Label("Start Session", systemImage: "play.fill")
                    }
                    .buttonStyle(.borderedProminent)
                }

                Divider()

                VStack(alignment: .leading, spacing: 8) {
                    Text(model.syncStatus)
                        .font(.caption)
                    Button {
                        Task { await model.syncPending() }
                    } label: {
                        Label("Sync", systemImage: "arrow.triangle.2.circlepath")
                    }
                    .disabled(model.activeJournal != nil)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Pairing")
                        .font(.caption.bold())
                    TextField("Pairing code", text: $model.pairingCode)
                    TextField("Vault URL", text: $model.vaultURLString)
                    Button("Save") {
                        model.savePairing()
                    }
                    Button {
                        Task { await model.redeemPairingCode() }
                    } label: {
                        Label(model.hasDeviceToken ? "Paired" : "Pair Watch", systemImage: model.hasDeviceToken ? "checkmark.circle" : "link")
                    }
                    .disabled(model.hasDeviceToken)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("History")
                        .font(.caption.bold())
                    ForEach(model.savedJournals.prefix(5)) { journal in
                        HStack {
                            Text("\(journal.pitchCount)")
                                .font(.headline.monospacedDigit())
                            Text(journal.startedAt.formatted(date: .numeric, time: .shortened))
                                .font(.caption2)
                            Spacer()
                            Image(systemName: icon(for: journal.syncState))
                                .foregroundStyle(color(for: journal.syncState))
                        }
                    }
                }
            }
            .padding()
        }
        .onAppear {
            model.activate()
        }
    }

    private func timeString(_ seconds: Int) -> String {
        let minutes = seconds / 60
        let remainder = seconds % 60
        return String(format: "%02d:%02d", minutes, remainder)
    }

    private func icon(for state: JournalSyncState) -> String {
        switch state {
        case .localOnly: "tray"
        case .pending: "clock"
        case .synced: "checkmark.circle"
        case .failed: "exclamationmark.triangle"
        }
    }

    private func color(for state: JournalSyncState) -> Color {
        switch state {
        case .localOnly, .pending: .secondary
        case .synced: .green
        case .failed: .orange
        }
    }
}
#endif
