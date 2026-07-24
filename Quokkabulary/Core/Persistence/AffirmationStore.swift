import Foundation
import Observation

@Observable
final class AffirmationStore {
    static let shared = AffirmationStore()

    private(set) var affirmations: [Affirmation] = []

    // Observable stored property so views re-render immediately on dismiss
    private(set) var isTodayDismissed: Bool = false

    private let saveURL: URL = {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("affirmations.json")
    }()

    private static let dismissKey = "affirmationDismissedDate"

    private init() {
        load()
        refreshDismissState()
    }

    // MARK: - Daily Selection

    /// Deterministic per-calendar-day pick. Stable for the day; rotates through all affirmations.
    var todayAffirmation: Affirmation? {
        guard !affirmations.isEmpty else { return nil }
        let today = Calendar.current.startOfDay(for: Date())
        let dayIndex = Int(today.timeIntervalSinceReferenceDate / 86400)
        return affirmations[abs(dayIndex) % affirmations.count]
    }

    // MARK: - Dismissal

    func dismissToday() {
        UserDefaults.standard.set(Date(), forKey: Self.dismissKey)
        isTodayDismissed = true
    }

    /// Call on app foreground / view appear to handle the overnight edge case.
    func refreshDismissState() {
        guard let date = UserDefaults.standard.object(forKey: Self.dismissKey) as? Date else {
            isTodayDismissed = false
            return
        }
        isTodayDismissed = Calendar.current.isDateInToday(date)
    }

    // MARK: - CRUD

    func add(_ affirmation: Affirmation) {
        affirmations.insert(affirmation, at: 0)   // newest first
        save()
    }

    func update(_ affirmation: Affirmation) {
        guard let idx = affirmations.firstIndex(where: { $0.id == affirmation.id }) else { return }
        affirmations[idx] = affirmation
        save()
    }

    func delete(_ affirmation: Affirmation) {
        affirmations.removeAll { $0.id == affirmation.id }
        save()
    }

    // MARK: - Persistence

    private func save() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(affirmations) else { return }
        try? data.write(to: saveURL, options: .atomic)
    }

    private func load() {
        guard let data = try? Data(contentsOf: saveURL) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        affirmations = (try? decoder.decode([Affirmation].self, from: data)) ?? []
    }
}
