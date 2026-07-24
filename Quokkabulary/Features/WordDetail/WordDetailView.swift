import SwiftUI

struct WordDetailView: View {
    let word: VocabWord
    var onLearned: (() -> Void)? = nil
    var onReviewLater: (() -> Void)? = nil

    @Environment(WordStore.self) private var wordStore
    @Environment(ToastManager.self) private var toastManager
    @State private var speaker = WordSpeaker()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isLearned: Bool { wordStore.word(for: word.id)?.learned ?? false }
    private var isReview: Bool { wordStore.word(for: word.id)?.reviewAfter != nil }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                headerSection
                definitionSection
                exampleSection
                actionButtons
            }
            .padding(24)
        }
        .navigationTitle(word.text)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(word.text)
                .font(.largeTitle.bold())

            HStack(spacing: 8) {
                Text(word.phonetic)
                    .font(.title3)
                    .foregroundStyle(.secondary)
                Text("·")
                    .foregroundStyle(.tertiary)
                Text(word.partOfSpeech)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Color.accentColor)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.accentColor.opacity(0.12), in: Capsule())
            }

            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                speaker.speak(word.text, language: word.language)
            } label: {
                Label {
                    Text(speaker.isSpeaking ? "Stop" : "Listen")
                } icon: {
                    Image(systemName: speaker.isSpeaking ? "stop.circle.fill" : "speaker.wave.2.fill")
                        .contentTransition(.symbolEffect(.replace))
                        .symbolEffect(.pulse, isActive: speaker.isSpeaking && !reduceMotion)
                }
            }
            .buttonStyle(.bordered)
            .tint(Color.accentColor)
        }
    }

    private var definitionSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Definition")
                .font(.headline)
            Text(word.definition)
                .font(.body)
        }
    }

    private var exampleSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Example")
                .font(.headline)
            Text(word.example)
                .font(.body)
                .italic()
                .foregroundStyle(.secondary)
        }
    }

    private var actionButtons: some View {
        HStack(spacing: 12) {
            Button {
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                let levelBefore = LevelInfo.current(for: wordStore.totalLearned)
                toastManager.show("Learned: \(word.text)")
                wordStore.markLearned(word)
                let totalAfter = wordStore.totalLearned
                let streakAfter = wordStore.currentStreak
                let levelAfter = LevelInfo.current(for: totalAfter)
                // Delay post-mutation celebrations so the "Learned:" toast shows first
                Task { @MainActor in
                    try? await Task.sleep(for: .seconds(1.8))
                    if levelBefore != levelAfter {
                        AchievementManager.shared.celebrateLevelUp(to: levelAfter)
                        try? await Task.sleep(for: .seconds(2.0))
                    }
                    AchievementManager.shared.checkProgress(totalLearned: totalAfter, streak: streakAfter)
                }
                onLearned?()
            } label: {
                Label("Learned", systemImage: "checkmark.circle.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(isLearned ? .green : Color.accentColor)

            Button {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                wordStore.markReviewLater(word)
                onReviewLater?()
            } label: {
                Label("Review Later", systemImage: "bookmark.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .tint(isReview ? .orange : Color.accentColor)
        }
    }
}

#Preview {
    NavigationStack {
        WordDetailView(word: VocabWord(
            id: UUID(),
            text: "Ephemeral",
            phonetic: "/ɪˈfem.ər.əl/",
            partOfSpeech: "adjective",
            definition: "Lasting for a very short time.",
            example: "The ephemeral beauty of cherry blossoms makes them all the more precious.",
            language: "en"
        ))
        .environment(WordStore.shared)
        .toastOverlay()
        .environment(ToastManager.shared)
    }
}
