import Foundation

enum AchievementKind: String, Codable {
    case wordsLearned, streak
}

struct Achievement: Identifiable, Codable {
    let id: String
    let title: String
    let description: String
    let iconSymbol: String
    let threshold: Int
    let kind: AchievementKind
    var unlockedAt: Date? = nil

    var isUnlocked: Bool { unlockedAt != nil }
}

// MARK: - Seeded achievements

extension Achievement {
    static let all: [Achievement] = wordsLearnedMilestones + streakMilestones

    private static let wordsLearnedMilestones: [Achievement] = [
        Achievement(id: "words_10",  title: "First Steps",        description: "Learn 10 words",  iconSymbol: "figure.walk",       threshold: 10,  kind: .wordsLearned),
        Achievement(id: "words_25",  title: "Word Explorer",       description: "Learn 25 words",  iconSymbol: "binoculars.fill",    threshold: 25,  kind: .wordsLearned),
        Achievement(id: "words_50",  title: "Vocabulary Voyager",  description: "Learn 50 words",  iconSymbol: "airplane.departure", threshold: 50,  kind: .wordsLearned),
        Achievement(id: "words_100", title: "Lexicon Adventurer",  description: "Learn 100 words", iconSymbol: "mountain.2.fill",    threshold: 100, kind: .wordsLearned),
        Achievement(id: "words_150", title: "Quokkabulary Master", description: "Learn 150 words", iconSymbol: "crown.fill",         threshold: 150, kind: .wordsLearned),
    ]

    private static let streakMilestones: [Achievement] = [
        Achievement(id: "streak_3",   title: "Getting Started",  description: "3-day streak",   iconSymbol: "flame",      threshold: 3,   kind: .streak),
        Achievement(id: "streak_7",   title: "One Week Strong",  description: "7-day streak",   iconSymbol: "flame.fill", threshold: 7,   kind: .streak),
        Achievement(id: "streak_30",  title: "Habit Formed",     description: "30-day streak",  iconSymbol: "bolt.fill",  threshold: 30,  kind: .streak),
        Achievement(id: "streak_100", title: "Unstoppable",      description: "100-day streak", iconSymbol: "star.fill",  threshold: 100, kind: .streak),
    ]
}

// MARK: - Level titles

struct LevelInfo: Equatable {
    let title: String
    let minWords: Int

    static let tiers: [LevelInfo] = [
        LevelInfo(title: "Curious Quokka",      minWords: 0),
        LevelInfo(title: "Word Explorer",        minWords: 10),
        LevelInfo(title: "Vocabulary Voyager",   minWords: 25),
        LevelInfo(title: "Lexicon Adventurer",   minWords: 50),
        LevelInfo(title: "Wordsmith",            minWords: 100),
        LevelInfo(title: "Quokkabulary Master",  minWords: 150),
    ]

    static func current(for count: Int) -> LevelInfo {
        tiers.reversed().first { count >= $0.minWords } ?? tiers[0]
    }
}
