import SwiftUI

struct BeginnerLessonView: View {
    let unitWords: [VocabWord]
    @State private var currentIndex: Int

    @Environment(WordStore.self) private var wordStore
    @Environment(ToastManager.self) private var toastManager
    @State private var speaker = WordSpeaker()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // MARK: - Derived state

    private var currentWord: VocabWord { unitWords[currentIndex] }

    private var isLearned: Bool { wordStore.word(for: currentWord.id)?.learned ?? false }
    private var isReview:  Bool { wordStore.word(for: currentWord.id)?.reviewAfter != nil }

    private var unitLabel: String {
        switch currentWord.unit {
        case "alphabet": return "Letter"
        case "numbers":  return "Number"
        default:         return "Item"
        }
    }

    private var viewTitle: String {
        switch currentWord.unit {
        case "alphabet": return "Alphabet"
        case "numbers":  return "Numbers"
        default:         return "Lesson"
        }
    }

    init(unitWords: [VocabWord], startingAt index: Int = 0) {
        self.unitWords = unitWords
        self._currentIndex = State(initialValue: max(0, min(index, unitWords.count - 1)))
    }

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            progressBar

            TabView(selection: $currentIndex) {
                ForEach(Array(unitWords.enumerated()), id: \.offset) { index, word in
                    lessonCard(for: word)
                        .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            actionButtons
                .padding(.horizontal, 20)
                .padding(.bottom, 28)
                .padding(.top, 10)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(viewTitle)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { scheduleAutoPlay() }
        .onChange(of: currentIndex) {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            scheduleAutoPlay()
        }
    }

    // MARK: - Progress Bar

    private var progressBar: some View {
        VStack(spacing: 6) {
            HStack {
                Text("\(unitLabel) \(currentIndex + 1) of \(unitWords.count)")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                Spacer()
                // Swipe hint
                Label("Swipe to navigate", systemImage: "arrow.left.arrow.right")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .labelStyle(.iconOnly)
            }
            .padding(.horizontal, 20)

            ProgressView(value: Double(currentIndex + 1), total: Double(unitWords.count))
                .tint(Color("QuokkabularyPrimary"))
                .animation(.quokkaGentle, value: currentIndex)
                .padding(.horizontal, 20)
        }
        .padding(.top, 14)
        .padding(.bottom, 10)
    }

    // MARK: - Lesson Card

    @ViewBuilder
    private func lessonCard(for word: VocabWord) -> some View {
        ScrollView {
            VStack(spacing: 20) {
                heroCard(for: word)

                if let order = word.order, word.partOfSpeech == "number", order <= 10 {
                    numberDotsCard(count: order)
                }

                if !word.example.isEmpty {
                    exampleCard(for: word)
                }

                micHint
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
    }

    // MARK: - Hero Card

    private func heroCard(for word: VocabWord) -> some View {
        VStack(spacing: 18) {
            // Large letter / number
            Text(word.text)
                .font(.system(size: 112, weight: .bold, design: .rounded))
                .minimumScaleFactor(0.28)
                .lineLimit(1)
                .foregroundStyle(Color("QuokkabularyPrimary"))
                .frame(maxWidth: .infinity)
                .padding(.top, 8)
                .accessibilityLabel("\(unitLabel): \(word.text)")

            // Phonetic
            Text(word.phonetic)
                .font(.title3)
                .foregroundStyle(.secondary)

            Divider()
                .padding(.horizontal, 20)

            // Listen button
            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                speaker.speak(word.text, language: word.language)
            } label: {
                Label {
                    Text(speaker.isSpeaking ? "Stop" : "Listen")
                        .fontWeight(.medium)
                } icon: {
                    Image(systemName: speaker.isSpeaking ? "stop.circle.fill" : "speaker.wave.2.fill")
                        .contentTransition(.symbolEffect(.replace))
                        .symbolEffect(.pulse, isActive: speaker.isSpeaking && !reduceMotion)
                }
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .tint(Color("QuokkabularyPrimary"))
            .accessibilityLabel(speaker.isSpeaking ? "Stop audio" : "Listen to pronunciation")

            // Definition
            Text(word.definition)
                .font(.body.weight(.medium))
                .multilineTextAlignment(.center)
                .foregroundStyle(.primary)
                .padding(.bottom, 8)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 24)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: .black.opacity(0.06), radius: 10, x: 0, y: 4)
    }

    // MARK: - Number Dots

    private func numberDotsCard(count: Int) -> some View {
        HStack(spacing: 10) {
            ForEach(0..<count, id: \.self) { _ in
                Circle()
                    .fill(Color("QuokkabularyPrimary"))
                    .frame(width: 14, height: 14)
            }
        }
        .padding(.vertical, 16)
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity, alignment: .center)
        .background(Color("QuokkabularyPrimary").opacity(0.07))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityLabel("\(count) dots representing the number \(count)")
    }

    // MARK: - Example Card

    private func exampleCard(for word: VocabWord) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: "quote.bubble.fill")
                .font(.title3)
                .foregroundStyle(Color("QuokkabularyPrimary").opacity(0.6))
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 4) {
                Text("Example")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                    .kerning(0.5)
                Text(word.example)
                    .font(.body)
                    .italic()
                    .foregroundStyle(.primary)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color("QuokkabularyPrimary").opacity(0.07))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    // MARK: - Mic Hint (stub)

    private var micHint: some View {
        Label("Pronunciation practice — coming soon", systemImage: "mic")
            .font(.caption)
            .foregroundStyle(.tertiary)
            .frame(maxWidth: .infinity)
            .padding(.bottom, 4)
    }

    // MARK: - Action Buttons

    private var actionButtons: some View {
        HStack(spacing: 12) {
            Button {
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                let levelBefore = LevelInfo.current(for: wordStore.totalLearned)
                toastManager.show("Learned: \(currentWord.text)")
                wordStore.markLearned(currentWord)
                let totalAfter = wordStore.totalLearned
                let streakAfter = wordStore.currentStreak
                let levelAfter = LevelInfo.current(for: totalAfter)
                Task { @MainActor in
                    try? await Task.sleep(for: .seconds(1.8))
                    if levelBefore != levelAfter {
                        AchievementManager.shared.celebrateLevelUp(to: levelAfter)
                        try? await Task.sleep(for: .seconds(2.0))
                    }
                    AchievementManager.shared.checkProgress(totalLearned: totalAfter, streak: streakAfter)
                }
            } label: {
                Label(isLearned ? "Learned ✓" : "Mark Learned", systemImage: "checkmark.circle.fill")
                    .frame(maxWidth: .infinity)
                    .fontWeight(.semibold)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .tint(isLearned ? .green : Color("QuokkabularyPrimary"))

            Button {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                wordStore.markReviewLater(currentWord)
            } label: {
                Image(systemName: isReview ? "bookmark.fill" : "bookmark")
                    .font(.body.weight(.semibold))
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .tint(isReview ? .orange : Color("QuokkabularyPrimary"))
            .accessibilityLabel(isReview ? "Marked for review" : "Review later")
        }
    }

    // MARK: - Audio

    private func scheduleAutoPlay() {
        guard !UIAccessibility.isVoiceOverRunning else { return }
        let word = currentWord
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(300))
            speaker.speak(word.text, language: word.language)
        }
    }
}

#Preview {
    let words = WordStore.shared.wordsInUnit("alphabet")
    return NavigationStack {
        BeginnerLessonView(unitWords: words.isEmpty ? [
            VocabWord(text: "A", phonetic: "/a/", partOfSpeech: "letter",
                      definition: "Pronounced like 'a' in 'father'",
                      example: "avion (airplane)", language: "fr",
                      unit: "alphabet", order: 1)
        ] : words)
        .environment(WordStore.shared)
        .toastOverlay()
        .environment(ToastManager.shared)
    }
}
