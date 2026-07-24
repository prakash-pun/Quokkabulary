import Foundation
import SwiftUI
import Observation

@Observable
final class AchievementManager {
    static let shared = AchievementManager()
    private init() { load() }

    private(set) var achievements: [Achievement] = Achievement.all

    // MARK: - Progress Check

    // Call after every markLearned action, from a Task { @MainActor in } so that
    // ToastManager.show() and MascotManager.setState() run on the main thread.
    func checkProgress(totalLearned: Int, streak: Int) {
        var changed = false
        for i in achievements.indices {
            guard !achievements[i].isUnlocked else { continue }
            let met = achievements[i].kind == .wordsLearned
                ? totalLearned >= achievements[i].threshold
                : streak >= achievements[i].threshold
            guard met else { continue }
            achievements[i].unlockedAt = Date()
            changed = true
            celebrate(achievement: achievements[i])
        }
        if changed { save() }
    }

    // MARK: - Centralized Celebration

    // Single function that always fires haptic + toast + mascot together.
    private func celebrate(achievement: Achievement) {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        ToastManager.shared.show(achievement.title, icon: "trophy.fill", iconColor: .orange)
        MascotManager.shared.setState(.celebrating, duration: 2.0)
    }

    // Called when the user crosses into a new level tier.
    func celebrateLevelUp(to level: LevelInfo) {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        ToastManager.shared.show(level.title, icon: "rosette", iconColor: Color("QuokkabularyPrimary"))
        MascotManager.shared.setState(.excited, duration: 1.5)
    }

    // MARK: - Persistence

    private let saveURL: URL = FileManager.default
        .urls(for: .documentDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("achievements.json")

    private func save() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(achievements) else { return }
        try? data.write(to: saveURL, options: .atomic)
    }

    private func load() {
        guard let data = try? Data(contentsOf: saveURL) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let saved = try? decoder.decode([Achievement].self, from: data) else { return }
        // Merge saved unlock dates into the full seeded list so new achievements
        // added in future app versions start locked.
        let savedMap = Dictionary(uniqueKeysWithValues: saved.map { ($0.id, $0) })
        achievements = Achievement.all.map { a in
            var merged = a
            merged.unlockedAt = savedMap[a.id]?.unlockedAt
            return merged
        }
    }
}
