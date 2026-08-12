#if os(iOS)
import SwiftData
import SwiftUI

struct RootView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \LocalAthleteMirror.createdAt) private var athletes: [LocalAthleteMirror]
    @Query(sort: \LocalThrowingSessionMirror.startedAt, order: .reverse) private var sessions: [LocalThrowingSessionMirror]
    @Query(sort: \LocalThrowingEventMirror.occurredAt, order: .reverse) private var events: [LocalThrowingEventMirror]
    @Query(sort: \LocalVideoAssetMirror.createdAt, order: .reverse) private var videos: [LocalVideoAssetMirror]
    @Query(sort: \LocalMechanicalObservationMirror.observedAt, order: .reverse) private var observations: [LocalMechanicalObservationMirror]

    @StateObject private var model = PitcherAppModel()
    @State private var selectedAthleteID: UUID?

    var body: some View {
        TabView {
            NavigationStack {
                dashboard
                    .navigationTitle("Pitcher Passport")
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button {
                                model.recordSheetPresented = true
                            } label: {
                                Label("Record Session", systemImage: "plus.circle.fill")
                            }
                            .disabled(activeAthlete == nil)
                        }
                        ToolbarItem(placement: .topBarLeading) {
                            Button {
                                model.athleteSheetPresented = true
                            } label: {
                                Label("Add Athlete", systemImage: "person.badge.plus")
                            }
                        }
                    }
            }
            .tabItem { Label("Home", systemImage: "house") }

            NavigationStack {
                ledger
                    .navigationTitle("Throwing Ledger")
            }
            .tabItem { Label("Ledger", systemImage: "list.bullet.rectangle") }

            NavigationStack {
                videoReview
                    .navigationTitle("Video")
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button {
                                model.videoSheetPresented = true
                            } label: {
                                Label("Capture Video", systemImage: "video.badge.plus")
                            }
                            .disabled(activeAthlete == nil)
                        }
                    }
            }
            .tabItem { Label("Video", systemImage: "video") }

            NavigationStack {
                ProfileVaultView(
                    model: model,
                    athletes: athletes,
                    activeAthlete: activeAthlete,
                    selectedAthleteID: $selectedAthleteID,
                    sessions: sessions,
                    events: events,
                    videos: videos,
                    observations: observations
                )
                .navigationTitle("Profile")
            }
            .tabItem { Label("Profile", systemImage: "person.crop.circle") }
        }
        .task {
            model.bootstrap()
            if selectedAthleteID == nil {
                selectedAthleteID = athletes.first?.id
            }
        }
        .onChange(of: athletes.map(\.id)) { _, ids in
            if selectedAthleteID == nil || !ids.contains(selectedAthleteID!) {
                selectedAthleteID = ids.first
            }
        }
        .sheet(isPresented: $model.recordSheetPresented) {
            if let activeAthlete {
                RecordSessionSheet(model: model, athlete: activeAthlete)
            }
        }
        .sheet(isPresented: $model.videoSheetPresented) {
            if let activeAthlete {
                VideoCaptureSheet(
                    model: model,
                    athlete: activeAthlete,
                    sessions: athleteSessions
                )
            }
        }
        .sheet(isPresented: $model.athleteSheetPresented) {
            AthleteProfileSheet(model: model)
        }
    }

    private var activeAthlete: LocalAthleteMirror? {
        if let selectedAthleteID,
           let selected = athletes.first(where: { $0.id == selectedAthleteID }) {
            return selected
        }
        return athletes.first
    }

    private var athleteEvents: [ThrowingEvent] {
        guard let activeAthlete else { return [] }
        return events
            .filter { $0.athleteID == activeAthlete.id }
            .map { $0.sharedEvent() }
    }

    private var athleteSessions: [LocalThrowingSessionMirror] {
        guard let activeAthlete else { return [] }
        return sessions.filter { $0.athleteID == activeAthlete.id }
    }

    private var dashboard: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let athlete = activeAthlete {
                    athleteHeader(athlete)
                    restCard(athlete)
                    mechanicsCard
                    quickActions
                    recentSessions
                } else {
                    VStack(spacing: 16) {
                        ContentUnavailableView(
                            "No Athlete",
                            systemImage: "figure.baseball",
                            description: Text("Create a parent-managed athlete profile to begin a Pitcher Passport.")
                        )
                        Button {
                            model.athleteSheetPresented = true
                        } label: {
                            Label("Create Athlete", systemImage: "person.badge.plus")
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(16)
        }
    }

    private func athleteHeader(_ athlete: LocalAthleteMirror) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(athlete.displayName.uppercased())
                .font(.title.bold())
            HStack(spacing: 12) {
                Label("League age \(athlete.leagueAge())", systemImage: "calendar")
                Label(athlete.handedness.rawValue.capitalized, systemImage: "hand.raised")
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
            if let lastSyncedAt = athlete.lastSyncedAt {
                Label("Synced \(lastSyncedAt.formatted(date: .abbreviated, time: .shortened))", systemImage: "checkmark.icloud")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func restCard(_ athlete: LocalAthleteMirror) -> some View {
        let rest = RestRuleCalculator.requirement(
            athleteID: athlete.id,
            leagueAge: athlete.leagueAge(),
            events: athleteEvents,
            asOfDate: Date()
        )
        return VStack(alignment: .leading, spacing: 12) {
            Label("Arm / Throwing Status", systemImage: icon(for: rest.status))
                .font(.headline)
            Text(label(for: rest.status))
                .font(.system(size: 34, weight: .bold, design: .rounded))
            LabeledContent("Rest requirement", value: "\(rest.calendarDaysRequired) days")
            LabeledContent("Today game pitches", value: "\(rest.officialPitchesToday) / \(rest.dailyPitchLimit)")
            Text(rest.reason)
                .foregroundStyle(.secondary)
            ForEach(rest.warnings, id: \.self) { warning in
                Label(warning, systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.orange)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8))
    }

    private var mechanicsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Mechanics", systemImage: "figure.run")
                .font(.headline)
            if let latest = observations.first {
                Text("Mechanical observation saved")
                    .font(.title3.bold())
                Text(latest.summary.isEmpty ? latest.modelVersion : latest.summary)
                    .foregroundStyle(.secondary)
                Text("Confidence \(Int((latest.confidence * 100).rounded()))%")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text("No significant change")
                    .font(.title3.bold())
                Text(model.latestObservationMessage)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8))
    }

    private var quickActions: some View {
        HStack {
            Button {
                model.recordSheetPresented = true
            } label: {
                Label("Record Session", systemImage: "plus.circle")
            }
            .buttonStyle(.borderedProminent)

            Button {
                model.videoSheetPresented = true
            } label: {
                Label("Capture", systemImage: "video")
            }
            .buttonStyle(.bordered)
        }
    }

    private var recentSessions: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Recent Sessions")
                .font(.headline)
            ForEach(athleteSessions.prefix(5)) { session in
                NavigationLink {
                    SessionDetailView(session: session, events: eventsForSession(session.id), videos: videosForSession(session.id))
                } label: {
                    HStack {
                        VStack(alignment: .leading) {
                            Text(session.title)
                                .font(.body.weight(.medium))
                            Text(session.startedAt.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text("\(eventsForSession(session.id).reduce(0) { $0 + $1.count })")
                            .font(.headline.monospacedDigit())
                    }
                }
                .buttonStyle(.plain)
                Divider()
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8))
    }

    private var ledger: some View {
        let summary = ThrowingLedgerSummary(events: athleteEvents)
        return List {
            Section("Today") {
                LedgerRow(title: "Game pitches", value: summary.gamePitches, systemImage: "baseball")
                LedgerRow(title: "Bullpen pitches", value: summary.bullpenPitches, systemImage: "target")
                LedgerRow(title: "Warmup throws", value: summary.warmupThrows, systemImage: "flame")
                LedgerRow(title: "Long toss", value: summary.longTossThrows, systemImage: "arrow.up.right")
                LedgerRow(title: "Lessons", value: summary.lessonThrows, systemImage: "person.2")
                LedgerRow(title: "Other throwing", value: summary.otherThrows, systemImage: "ellipsis.circle")
            }
            Section("Recorded throwing events") {
                LabeledContent("Total", value: "\(summary.recordedThrowingEvents)")
                Text("Throwing categories remain separate; total recorded throws are not treated as official game pitches.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var videoReview: some View {
        List {
            Section("Capture") {
                Text(model.latestObservationMessage)
                    .foregroundStyle(.secondary)
                Button {
                    model.videoSheetPresented = true
                } label: {
                    Label("Capture or Attach Video", systemImage: "video.badge.plus")
                }
            }
            Section("Videos") {
                ForEach(videos.prefix(20)) { video in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(video.capturePresetRaw.capitalized)
                            .font(.body.weight(.medium))
                        Text(video.createdAt.formatted(date: .abbreviated, time: .shortened))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            Section("Mechanical Observations") {
                ForEach(observations.prefix(20)) { observation in
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Mechanical observation")
                            .font(.body.weight(.medium))
                        Text(observation.summary)
                            .foregroundStyle(.secondary)
                        Text(observation.modelVersion)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private func eventsForSession(_ sessionID: UUID) -> [LocalThrowingEventMirror] {
        events.filter { $0.sessionID == sessionID }
    }

    private func videosForSession(_ sessionID: UUID) -> [LocalVideoAssetMirror] {
        videos.filter { $0.sessionID == sessionID }
    }

    private func icon(for status: RestStatus) -> String {
        switch status {
        case .normal: "checkmark.circle"
        case .information: "info.circle"
        case .review: "exclamationmark.triangle"
        case .blocked: "xmark.octagon"
        }
    }

    private func label(for status: RestStatus) -> String {
        switch status {
        case .normal: "Normal"
        case .information: "Rest Rule"
        case .review: "Review"
        case .blocked: "Stop"
        }
    }
}

private struct ProfileVaultView: View {
    @Environment(\.modelContext) private var context
    @ObservedObject var model: PitcherAppModel
    var athletes: [LocalAthleteMirror]
    var activeAthlete: LocalAthleteMirror?
    @Binding var selectedAthleteID: UUID?
    var sessions: [LocalThrowingSessionMirror]
    var events: [LocalThrowingEventMirror]
    var videos: [LocalVideoAssetMirror]
    var observations: [LocalMechanicalObservationMirror]

    @State private var baseURL = ""
    @State private var bearerToken = ""

    var body: some View {
        List {
            Section("Athletes") {
                if athletes.isEmpty {
                    Button {
                        model.athleteSheetPresented = true
                    } label: {
                        Label("Create Athlete", systemImage: "person.badge.plus")
                    }
                } else {
                    ForEach(athletes) { athlete in
                        Button {
                            selectedAthleteID = athlete.id
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(athlete.displayName)
                                        .font(.body.weight(.medium))
                                    Text("League age \(athlete.leagueAge())")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                if activeAthlete?.id == athlete.id {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.green)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                    Button {
                        model.athleteSheetPresented = true
                    } label: {
                        Label("Add Athlete", systemImage: "person.badge.plus")
                    }
                }
            }

            Section("Vault") {
                TextField("Vault URL", text: $baseURL)
                    .textInputAutocapitalization(.never)
                    .keyboardType(.URL)
                TextField("Bearer token", text: $bearerToken)
                    .textInputAutocapitalization(.never)
                Text(model.syncStatus)
                    .foregroundStyle(.secondary)
                Button {
                    model.saveVaultSettings(baseURL: baseURL, bearerToken: bearerToken)
                } label: {
                    Label("Save Settings", systemImage: "externaldrive")
                }
                Button {
                    model.saveVaultSettings(baseURL: baseURL, bearerToken: bearerToken)
                    Task { await model.authenticateVault() }
                } label: {
                    Label("Authenticate Parent", systemImage: "person.badge.key")
                }
                .disabled(baseURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                Button {
                    guard let activeAthlete else { return }
                    model.saveVaultSettings(baseURL: baseURL, bearerToken: bearerToken.isEmpty ? model.vaultBearerToken : bearerToken)
                    Task { await model.createWatchPairingCode(for: activeAthlete) }
                } label: {
                    Label("Generate Watch Code", systemImage: "applewatch")
                }
                .disabled(activeAthlete == nil || baseURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                if !model.watchPairingCode.isEmpty {
                    LabeledContent("Watch code", value: model.watchPairingCode)
                        .font(.title3.monospacedDigit())
                }
                Button {
                    guard let activeAthlete else { return }
                    model.saveVaultSettings(baseURL: baseURL, bearerToken: bearerToken.isEmpty ? model.vaultBearerToken : bearerToken)
                    Task {
                        await model.syncToVault(
                            context: context,
                            athlete: activeAthlete,
                            sessions: sessions,
                            events: events,
                            videos: videos,
                            observations: observations
                        )
                    }
                } label: {
                    Label("Sync Now", systemImage: "arrow.triangle.2.circlepath")
                }
                .disabled(activeAthlete == nil || baseURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }

            Section("Privacy") {
                Text("Parent-managed athlete records sync to the first-party vault. Throwing, video metadata, mechanics observations, warnings, and provenance stay athlete-scoped.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .onAppear {
            baseURL = model.vaultBaseURLString
            bearerToken = model.vaultBearerToken
        }
        .onChange(of: model.vaultBearerToken) { _, token in
            bearerToken = token
        }
        .onChange(of: model.vaultBaseURLString) { _, url in
            baseURL = url
        }
    }
}

private struct AthleteProfileSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @ObservedObject var model: PitcherAppModel

    @State private var givenName = ""
    @State private var familyName = ""
    @State private var dateOfBirth = Calendar.current.date(from: DateComponents(year: 2017, month: 5, day: 1)) ?? Date()
    @State private var handedness: ThrowingHandedness = .right
    @State private var parentConsent = true

    var body: some View {
        NavigationStack {
            Form {
                Section("Athlete") {
                    TextField("First name", text: $givenName)
                    TextField("Last name", text: $familyName)
                    DatePicker("Date of birth", selection: $dateOfBirth, displayedComponents: .date)
                    Picker("Handedness", selection: $handedness) {
                        Text("Right").tag(ThrowingHandedness.right)
                        Text("Left").tag(ThrowingHandedness.left)
                        Text("Switch").tag(ThrowingHandedness.switchThrower)
                    }
                }
                Section("Parent Consent") {
                    Toggle("I am the parent or guardian managing this athlete record.", isOn: $parentConsent)
                    Text("For under-13 athletes, the first implementation records parent consent before vault sync.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Athlete Profile")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        model.createAthlete(
                            context: context,
                            givenName: givenName,
                            familyName: familyName,
                            dateOfBirth: dateOfBirth,
                            handedness: handedness,
                            consentCapturedAt: parentConsent ? Date() : nil
                        )
                        dismiss()
                    }
                    .disabled(givenName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !parentConsent)
                }
            }
        }
    }
}

private struct LedgerRow: View {
    var title: String
    var value: Int
    var systemImage: String

    var body: some View {
        LabeledContent {
            Text("\(value)")
                .font(.headline.monospacedDigit())
        } label: {
            Label(title, systemImage: systemImage)
        }
    }
}

private struct RecordSessionSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @ObservedObject var model: PitcherAppModel
    var athlete: LocalAthleteMirror

    @State private var type: ThrowingSessionType = .game
    @State private var category: ThrowingEventCategory = .gamePitch
    @State private var count = 0
    @State private var title = ""

    var body: some View {
        NavigationStack {
            Form {
                Picker("Session", selection: $type) {
                    ForEach(ThrowingSessionType.allCases, id: \.self) { value in
                        Text(value.rawValue.capitalized).tag(value)
                    }
                }
                Picker("Throwing", selection: $category) {
                    ForEach(ThrowingEventCategory.allCases, id: \.self) { value in
                        Text(value.rawValue.capitalized).tag(value)
                    }
                }
                Stepper(value: $count, in: 0...250) {
                    LabeledContent("Count", value: "\(count)")
                }
                TextField("Session title", text: $title)
            }
            .navigationTitle("Record Session")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        model.createSession(
                            context: context,
                            athlete: athlete,
                            type: type,
                            category: category,
                            count: count,
                            title: title
                        )
                        dismiss()
                    }
                    .disabled(count == 0)
                }
            }
        }
    }
}

private struct VideoCaptureSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @ObservedObject var model: PitcherAppModel
    var athlete: LocalAthleteMirror
    var sessions: [LocalThrowingSessionMirror]

    @State private var preset: VideoCapturePreset = .openSide
    @State private var selectedSessionID: UUID?
    @State private var cameraPresented = false

    var body: some View {
        NavigationStack {
            Form {
                Picker("Camera preset", selection: $preset) {
                    Text("Open-side").tag(VideoCapturePreset.openSide)
                    Text("Rear").tag(VideoCapturePreset.rear)
                }
                Picker("Session", selection: $selectedSessionID) {
                    Text("Create video session").tag(UUID?.none)
                    ForEach(sessions) { session in
                        Text(session.title).tag(UUID?.some(session.id))
                    }
                }
                Button {
                    cameraPresented = true
                } label: {
                    Label("Open Camera", systemImage: "camera")
                }
                Text("Record full body and mound in frame. Observations are saved as change-detection inputs, not diagnosis.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .navigationTitle("Video Capture")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
            .fullScreenCover(isPresented: $cameraPresented) {
                VideoRecorder { url in
                    cameraPresented = false
                    Task {
                        await model.attachVideo(
                            context: context,
                            athlete: athlete,
                            session: sessions.first(where: { $0.id == selectedSessionID }),
                            videoURL: url,
                            preset: preset
                        )
                    }
                } onCancel: {
                    cameraPresented = false
                }
                .ignoresSafeArea()
            }
        }
    }
}

private struct SessionDetailView: View {
    var session: LocalThrowingSessionMirror
    var events: [LocalThrowingEventMirror]
    var videos: [LocalVideoAssetMirror]

    var body: some View {
        List {
            Section("Session") {
                LabeledContent("Type", value: session.typeRaw.capitalized)
                LabeledContent("Started", value: session.startedAt.formatted(date: .abbreviated, time: .shortened))
                if let endedAt = session.endedAt {
                    LabeledContent("Ended", value: endedAt.formatted(date: .abbreviated, time: .shortened))
                }
            }
            Section("Throwing") {
                ForEach(events) { event in
                    LabeledContent(event.categoryRaw.capitalized, value: "\(event.count)")
                }
            }
            Section("Video") {
                LabeledContent("Clips", value: "\(videos.count)")
            }
        }
        .navigationTitle(session.title)
    }
}
#endif
