import SwiftUI
import AVFoundation

struct VoicePickerView: View {
    @AppStorage("preferredVoice.en") private var preferredVoiceID = ""
    @State private var previewSpeaker = VoicePreviewSpeaker()

    private var availableVoices: [AVSpeechSynthesisVoice] {
        AVSpeechSynthesisVoice.speechVoices().filter { $0.language.hasPrefix("en") }
    }

    private var groupedVoices: [(locale: String, voices: [AVSpeechSynthesisVoice])] {
        let byLocale = Dictionary(grouping: availableVoices) { $0.language }
        return byLocale
            .map { (key: $0.key, voices: $0.value.sorted { $0.name < $1.name }) }
            .sorted { localeName(for: $0.key) < localeName(for: $1.key) }
            .map { (locale: localeName(for: $0.key), voices: $0.voices) }
    }

    private var hasEnhancedVoices: Bool {
        availableVoices.contains { $0.quality != .default }
    }

    var body: some View {
        List {
            if !hasEnhancedVoices {
                Section {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "info.circle")
                            .foregroundStyle(.secondary)
                            .padding(.top, 1)
                        Text("For higher-quality voices, download them in **iOS Settings → Accessibility → Spoken Content → Voices**.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 2)
                }
            }

            ForEach(groupedVoices, id: \.locale) { group in
                Section(group.locale) {
                    ForEach(group.voices, id: \.identifier) { voice in
                        VoiceRow(
                            voice: voice,
                            isSelected: preferredVoiceID == voice.identifier,
                            isPreviewPlaying: previewSpeaker.activeVoiceID == voice.identifier,
                            onSelect: {
                                preferredVoiceID = voice.identifier
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            },
                            onPreview: { previewSpeaker.preview(voice) }
                        )
                    }
                }
            }
        }
        .navigationTitle("Voice")
        .navigationBarTitleDisplayMode(.large)
        .onDisappear { previewSpeaker.stop() }
    }

    private func localeName(for bcp47: String) -> String {
        Locale.current.localizedString(forIdentifier: bcp47) ?? bcp47
    }
}

private struct VoiceRow: View {
    let voice: AVSpeechSynthesisVoice
    let isSelected: Bool
    let isPreviewPlaying: Bool
    let onSelect: () -> Void
    let onPreview: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onSelect) {
                HStack {
                    HStack(spacing: 6) {
                        Text(voice.name)
                            .font(.body)
                            .foregroundStyle(.primary)
                        if let badge = qualityBadgeLabel {
                            Text(badge)
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(Color.accentColor, in: Capsule())
                        }
                    }
                    Spacer()
                    if isSelected {
                        Image(systemName: "checkmark")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Color.accentColor)
                    }
                }
            }
            .buttonStyle(.plain)

            Button(action: onPreview) {
                Image(systemName: isPreviewPlaying ? "stop.circle.fill" : "play.circle")
                    .font(.title3)
                    .foregroundStyle(Color.accentColor)
                    .contentTransition(.symbolEffect(.replace))
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 2)
    }

    private var qualityBadgeLabel: String? {
        switch voice.quality {
        case .enhanced: return "Enhanced"
        case .premium:  return "Premium"
        default:        return nil
        }
    }
}

@Observable
private final class VoicePreviewSpeaker: NSObject, AVSpeechSynthesizerDelegate {
    private let synthesizer = AVSpeechSynthesizer()
    private(set) var activeVoiceID: String? = nil

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func preview(_ voice: AVSpeechSynthesisVoice) {
        synthesizer.stopSpeaking(at: .immediate)
        if activeVoiceID == voice.identifier {
            // Second tap on same row — stop only
            activeVoiceID = nil
            return
        }
        let utterance = AVSpeechUtterance(string: "This is how I sound.")
        utterance.voice = voice
        utterance.rate = 0.45
        synthesizer.speak(utterance)
        activeVoiceID = voice.identifier
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
        activeVoiceID = nil
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        activeVoiceID = nil
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        activeVoiceID = nil
    }
}
