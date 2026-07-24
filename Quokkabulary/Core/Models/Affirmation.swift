import Foundation

struct Affirmation: Identifiable, Codable {
    let id: UUID
    var text: String
    var author: String?
    var source: String?
    var link: String?
    let dateAdded: Date

    init(
        id: UUID = UUID(),
        text: String,
        author: String? = nil,
        source: String? = nil,
        link: String? = nil,
        dateAdded: Date = Date()
    ) {
        self.id = id
        self.text = text
        self.author = author
        self.source = source
        self.link = link
        self.dateAdded = dateAdded
    }

    /// "— Author, Source", "— Author", "— Source", or nil when both are absent.
    var attribution: String? {
        let parts: [String] = [author, source].compactMap {
            guard let s = $0, !s.trimmingCharacters(in: .whitespaces).isEmpty else { return nil }
            return s
        }
        guard !parts.isEmpty else { return nil }
        return "— " + parts.joined(separator: ", ")
    }
}
