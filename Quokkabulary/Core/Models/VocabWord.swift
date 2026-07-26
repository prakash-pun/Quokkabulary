import Foundation

enum Difficulty: String, Codable, CaseIterable {
    case beginner, intermediate, advanced

    var label: String {
        switch self {
        case .beginner: "Beginner"
        case .intermediate: "Intermediate"
        case .advanced: "Advanced"
        }
    }
}

struct VocabWord: Identifiable, Codable {
    let id: UUID
    let text: String
    let phonetic: String
    let partOfSpeech: String
    let definition: String
    let example: String
    let language: String
    let unit: String?   // e.g. "alphabet", "numbers"; nil for general vocabulary
    let order: Int?     // position within the unit; nil for general vocabulary

    var learned: Bool
    var reviewAfter: Date?
    var notifiedAt: Date?  // The scheduled fire date; nil = not yet queued
    var learnedAt: Date?   // Set when the user explicitly marks the word learned

    // Derived from UUID — seed words encode their 1-based index (1-120) in hex
    // at positions 5–8 of the first UUID segment: a1b2XXXX-... 0001-0028=beginner,
    // 0029-0050=intermediate, 0051-0078=advanced.
    var difficulty: Difficulty {
        let hex = String(id.uuidString.prefix(8).suffix(4))
        guard let n = Int(hex, radix: 16), (1...120).contains(n) else { return .intermediate }
        if n <= 40 { return .beginner }
        if n <= 80 { return .intermediate }
        return .advanced
    }

    init(
        id: UUID = UUID(),
        text: String,
        phonetic: String,
        partOfSpeech: String,
        definition: String,
        example: String,
        language: String = "en",
        unit: String? = nil,
        order: Int? = nil,
        learned: Bool = false,
        reviewAfter: Date? = nil,
        notifiedAt: Date? = nil,
        learnedAt: Date? = nil
    ) {
        self.id = id
        self.text = text
        self.phonetic = phonetic
        self.partOfSpeech = partOfSpeech
        self.definition = definition
        self.example = example
        self.language = language
        self.unit = unit
        self.order = order
        self.learned = learned
        self.reviewAfter = reviewAfter
        self.notifiedAt = notifiedAt
        self.learnedAt = learnedAt
    }

    // Seed JSON won't contain state fields — decode them with safe defaults
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        text = try c.decode(String.self, forKey: .text)
        phonetic = try c.decode(String.self, forKey: .phonetic)
        partOfSpeech = try c.decode(String.self, forKey: .partOfSpeech)
        definition = try c.decode(String.self, forKey: .definition)
        example = try c.decode(String.self, forKey: .example)
        language = try c.decode(String.self, forKey: .language)
        unit = try c.decodeIfPresent(String.self, forKey: .unit)
        order = try c.decodeIfPresent(Int.self, forKey: .order)
        learned = try c.decodeIfPresent(Bool.self, forKey: .learned) ?? false
        reviewAfter = try c.decodeIfPresent(Date.self, forKey: .reviewAfter)
        notifiedAt = try c.decodeIfPresent(Date.self, forKey: .notifiedAt)
        learnedAt = try c.decodeIfPresent(Date.self, forKey: .learnedAt)
    }
}
