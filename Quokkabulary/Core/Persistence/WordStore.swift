import Foundation
import Observation

struct DayStat: Identifiable {
    let date: Date
    let count: Int
    var id: TimeInterval { date.timeIntervalSinceReferenceDate }

    var dayLabel: String {
        date.formatted(.dateTime.weekday(.abbreviated))
    }
}

@Observable
final class WordStore {
    static let shared = WordStore()

    private(set) var words: [VocabWord] = []

    // MARK: - Derived views

    var learnedWords: [VocabWord] {
        words.filter { $0.learned }
    }

    var reviewWords: [VocabWord] {
        words.filter { !$0.learned && $0.reviewAfter != nil }
    }

    // Most recently delivered word (notifiedAt in the past) that hasn't been learned
    var currentWord: VocabWord? {
        let now = Date()
        return words
            .filter { !$0.learned && ($0.notifiedAt.map { $0 <= now } ?? false) }
            .sorted { ($0.notifiedAt ?? .distantPast) > ($1.notifiedAt ?? .distantPast) }
            .first
    }

    // Words eligible for the next notification slots — unseen first, then overdue reviews
    func nextWordsToNotify(count: Int) -> [VocabWord] {
        let now = Date()
        let unseen = words.filter {
            !$0.learned && $0.notifiedAt == nil && $0.reviewAfter == nil
        }
        let dueReview = words.filter {
            !$0.learned && $0.notifiedAt == nil &&
            ($0.reviewAfter.map { $0 <= now } ?? false)
        }
        return Array((unseen + dueReview).prefix(count))
    }

    // Single entry point for both in-app learning and the notification scheduler.
    // Returns an already-delivered unactioned word if one exists (so it isn't skipped),
    // otherwise atomically claims the next eligible word from the queue.
    func nextWordToLearn() -> VocabWord? {
        let now = Date()

        // Prefer words whose notification has already fired — surface them before pulling new ones
        if let delivered = words.first(where: {
            !$0.learned && $0.reviewAfter == nil &&
            ($0.notifiedAt.map { $0 <= now } ?? false)
        }) {
            return delivered
        }

        // Claim the next unseen word, then fall back to overdue reviews
        let candidate = words.first(where: {
            !$0.learned && $0.notifiedAt == nil && $0.reviewAfter == nil
        }) ?? words.first(where: {
            !$0.learned && $0.notifiedAt == nil &&
            ($0.reviewAfter.map { $0 <= now } ?? false)
        })

        guard let candidate else { return nil }
        mutate(candidate.id) { $0.notifiedAt = now }
        return word(for: candidate.id)
    }

    // Non-mutating availability check — safe to call from view body
    var hasWordsToLearn: Bool {
        let now = Date()
        return words.contains {
            !$0.learned && (
                ($0.notifiedAt.map { $0 <= now } ?? false) ||
                ($0.notifiedAt == nil && $0.reviewAfter == nil) ||
                ($0.notifiedAt == nil && ($0.reviewAfter.map { $0 <= now } ?? false))
            )
        }
    }

    func word(for id: UUID) -> VocabWord? {
        words.first { $0.id == id }
    }

    // MARK: - French unit support

    var hasFrenchContent: Bool {
        words.contains { $0.language == "fr" }
    }

    func wordsInUnit(_ unit: String) -> [VocabWord] {
        words.filter { $0.unit == unit }
             .sorted { ($0.order ?? 0) < ($1.order ?? 0) }
    }

    func unitProgress(for unit: String) -> (seen: Int, total: Int) {
        let unitWords = wordsInUnit(unit)
        let seen = unitWords.filter { $0.learned || $0.notifiedAt != nil }.count
        return (seen, unitWords.count)
    }

    // MARK: - Stats

    var totalLearned: Int {
        words.filter { $0.learnedAt != nil }.count
    }

    // Consecutive days (going backwards from today) with at least one word learned.
    // Today is included if something was learned; if not, yesterday is checked first
    // so the streak stays alive until midnight.
    var currentStreak: Int {
        let calendar = Calendar.current
        let learnedDays = Set(
            words.compactMap { $0.learnedAt }.map { calendar.startOfDay(for: $0) }
        )
        guard !learnedDays.isEmpty else { return 0 }
        let today = calendar.startOfDay(for: Date())
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!
        var day = learnedDays.contains(today) ? today : yesterday
        guard learnedDays.contains(day) else { return 0 }
        var count = 0
        while learnedDays.contains(day) {
            count += 1
            day = calendar.date(byAdding: .day, value: -1, to: day)!
        }
        return count
    }

    // Last 7 days (oldest first) with per-day learned-word counts
    var weeklyLearned: [DayStat] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return (0..<7).reversed().map { offset in
            let day = calendar.date(byAdding: .day, value: -offset, to: today)!
            let count = words.filter {
                guard let at = $0.learnedAt else { return false }
                return calendar.isDate(at, inSameDayAs: day)
            }.count
            return DayStat(date: day, count: count)
        }
    }

    // Count of learned words per difficulty tier
    var learnedByTier: (beginner: Int, intermediate: Int, advanced: Int) {
        let learned = words.filter { $0.learnedAt != nil }
        return (
            beginner: learned.filter { $0.difficulty == .beginner }.count,
            intermediate: learned.filter { $0.difficulty == .intermediate }.count,
            advanced: learned.filter { $0.difficulty == .advanced }.count
        )
    }

    // MARK: - Mutations

    func addUserWord(_ word: VocabWord) {
        // Insert before the first unseen word so user-added words surface ahead of seed words
        let idx = words.firstIndex(where: {
            !$0.learned && $0.notifiedAt == nil && $0.reviewAfter == nil
        }) ?? words.count
        words.insert(word, at: idx)
        save()
    }

    func existingWord(matching text: String) -> VocabWord? {
        words.first { $0.text.caseInsensitiveCompare(text) == .orderedSame }
    }

    func markLearned(_ word: VocabWord) {
        mutate(word.id) {
            $0.learned = true
            $0.reviewAfter = nil
            $0.learnedAt = Date()
        }
    }

    func markReviewLater(_ word: VocabWord) {
        mutate(word.id) {
            $0.reviewAfter = Date().addingTimeInterval(3 * 24 * 60 * 60)  // 3 days
            $0.notifiedAt = nil  // Allow re-scheduling once review date passes
        }
    }

    func markNotified(_ id: UUID, at fireDate: Date) {
        mutate(id) { $0.notifiedAt = fireDate }
    }

    // MARK: - Persistence

    private let saveURL: URL = {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("words.json")
    }()

    private init() {
        load()
        if words.isEmpty {
            seedFromBundle()
        } else {
            mergeNewSeedWords()
        }
    }

    private func mutate(_ id: UUID, transform: (inout VocabWord) -> Void) {
        guard let index = words.firstIndex(where: { $0.id == id }) else { return }
        transform(&words[index])
        save()
    }

    private func save() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(words) else { return }
        try? data.write(to: saveURL, options: .atomic)
    }

    private func load() {
        guard let data = try? Data(contentsOf: saveURL) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        words = (try? decoder.decode([VocabWord].self, from: data)) ?? []
    }

    private func seedFromBundle() {
        guard let url = Bundle.main.url(forResource: "seed-words", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        words = (try? decoder.decode([VocabWord].self, from: data)) ?? []
        if !words.isEmpty { save() }
    }

    // Merges any seed words not yet in the store — runs on every launch for existing users,
    // so new content (French units, etc.) added to the bundle appears automatically.
    private func mergeNewSeedWords() {
        guard let url = Bundle.main.url(forResource: "seed-words", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let allSeedWords = try? decoder.decode([VocabWord].self, from: data) else { return }
        let existingIDs = Set(words.map { $0.id })
        let newWords = allSeedWords.filter { !existingIDs.contains($0.id) }
        guard !newWords.isEmpty else { return }
        words.append(contentsOf: newWords)
        save()
    }
}
