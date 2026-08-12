#if os(watchOS)
import Foundation

final class PitchingSessionJournalStore {
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()
    private let url: URL

    init(fileManager: FileManager = .default) {
        encoder.dateEncodingStrategy = .iso8601
        decoder.dateDecodingStrategy = .iso8601
        let directory = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory
        self.url = directory.appending(path: "pitching-session-journals.json")
    }

    func load() -> [PitchingSessionJournal] {
        guard let data = try? Data(contentsOf: url) else {
            return []
        }
        return (try? decoder.decode([PitchingSessionJournal].self, from: data)) ?? []
    }

    func upsert(_ journal: PitchingSessionJournal) {
        var journals = load()
        if let index = journals.firstIndex(where: { $0.id == journal.id }) {
            journals[index] = journal
        } else {
            journals.append(journal)
        }
        replaceAll(journals)
    }

    func replaceAll(_ journals: [PitchingSessionJournal]) {
        guard let data = try? encoder.encode(journals) else {
            return
        }
        try? data.write(to: url, options: [.atomic, .completeFileProtection])
    }
}
#endif
