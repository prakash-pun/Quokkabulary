import Foundation

struct DictionaryEntry: Decodable {
    let word: String
    let phonetics: [Phonetic]?
    let meanings: [Meaning]

    /// First phonetic text that isn't empty; empty string if none available.
    var primaryPhonetic: String {
        phonetics?.first { !($0.text ?? "").isEmpty }?.text ?? ""
    }

    struct Phonetic: Decodable {
        let text: String?
    }

    struct Meaning: Decodable {
        let partOfSpeech: String
        let definitions: [Definition]
    }

    struct Definition: Decodable {
        let definition: String
        let example: String?
    }
}

enum LookupError: Error {
    case wordNotFound      // API 404
    case networkFailure(Error)
    case invalidResponse
}

/// Thin wrapper around the Free Dictionary API. No API key required.
/// Caches successful lookups in memory for the session.
final class DictionaryLookupService {
    static let shared = DictionaryLookupService()
    private init() {}

    private var cache: [String: [DictionaryEntry]] = [:]

    func lookup(word: String) async throws -> [DictionaryEntry] {
        let key = word.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { throw LookupError.invalidResponse }

        if let cached = cache[key] { return cached }

        guard let encoded = key.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
              let url = URL(string: "https://api.dictionaryapi.dev/api/v2/entries/en/\(encoded)")
        else { throw LookupError.invalidResponse }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(from: url)
        } catch {
            throw LookupError.networkFailure(error)
        }

        guard let http = response as? HTTPURLResponse else { throw LookupError.invalidResponse }
        if http.statusCode == 404 { throw LookupError.wordNotFound }
        guard http.statusCode == 200 else { throw LookupError.invalidResponse }

        guard let entries = try? JSONDecoder().decode([DictionaryEntry].self, from: data),
              !entries.isEmpty
        else { throw LookupError.invalidResponse }

        cache[key] = entries
        return entries
    }
}
