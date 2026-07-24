import AVFoundation
import Observation

@Observable
final class WordSpeaker: NSObject, AVSpeechSynthesizerDelegate {
    private let synthesizer = AVSpeechSynthesizer()
    private(set) var isSpeaking = false

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func speak(_ text: String, language: String = "en") {
        if isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
            return
        }
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = resolvedVoice(for: language)
        utterance.rate = 0.45
        synthesizer.speak(utterance)
    }

    /// Returns the user's preferred voice for this language, falling back to the system default.
    private func resolvedVoice(for language: String) -> AVSpeechSynthesisVoice? {
        let key = "preferredVoice.\(language)"
        if let id = UserDefaults.standard.string(forKey: key),
           !id.isEmpty,
           let voice = AVSpeechSynthesisVoice(identifier: id) {
            return voice
        }
        // Preferred voice absent or no longer installed — use system default for this language.
        return AVSpeechSynthesisVoice(language: defaultBCP47(for: language))
    }

    private func defaultBCP47(for language: String) -> String {
        switch language {
        case "fr": return "fr-FR"
        default:   return "en-US"
        }
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        isSpeaking = true
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        isSpeaking = false
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        isSpeaking = false
    }
}
