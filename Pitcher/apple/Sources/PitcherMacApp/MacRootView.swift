#if os(macOS)
import SwiftUI

struct MacRootView: View {
    @ObservedObject var model: PitcherMacAppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            header
            Divider()
            HStack(alignment: .top, spacing: 32) {
                passportSummary
                seasonList
            }
            warningTimeline
        }
        .padding(24)
        .frame(minWidth: 760, minHeight: 500)
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Pitcher Passport")
                    .font(.largeTitle.bold())
                Text(model.athlete.displayName)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text("Archive \(model.manifest.archiveVersion)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var passportSummary: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Passport")
                .font(.headline)
            MetricRow(title: "Athlete since", value: "\(Calendar.current.component(.year, from: model.athlete.metadata.createdAt))")
            MetricRow(title: "Sessions", value: "\(model.manifest.counts.sessions)")
            MetricRow(title: "Recorded pitches", value: "\(model.manifest.counts.recordedPitches)")
            MetricRow(title: "Video sessions", value: "\(model.manifest.counts.videoSessions)")
            MetricRow(title: "Seasons", value: "\(model.manifest.counts.seasons)")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var seasonList: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Seasons")
                .font(.headline)
            ForEach(model.seasons) { season in
                VStack(alignment: .leading, spacing: 6) {
                    Text(season.label)
                        .font(.title3.bold())
                    Text("League age \(season.leagueAge)")
                        .foregroundStyle(.secondary)
                    Text("Policy \(season.rulePolicyID ?? "None")")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Divider()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var warningTimeline: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Warning Timeline")
                .font(.headline)
            ForEach(model.warnings) { warning in
                HStack(alignment: .firstTextBaseline) {
                    Image(systemName: "info.circle")
                        .foregroundStyle(.blue)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(warning.title)
                            .font(.body.weight(.medium))
                        Text(warning.explanation)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }
}

private struct MetricRow: View {
    var title: String
    var value: String

    var body: some View {
        LabeledContent(title, value: value)
    }
}
#endif
