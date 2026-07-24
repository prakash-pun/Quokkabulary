import SwiftUI

struct TodayView: View {
    @Environment(WordStore.self) private var wordStore
    @Environment(DeepLinkState.self) private var deepLinkState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    @State private var navigationPath = NavigationPath()
    @State private var sessionWord: VocabWord? = nil
    @State private var sessionLearnedCount = 0
    @State private var sessionReviewCount = 0
    @State private var showSummary = false

    var body: some View {
        NavigationStack(path: $navigationPath) {
            currentContent
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        NavigationLink { SettingsView() } label: {
                            Label("Settings", systemImage: "gear")
                        }
                    }
                }
                .navigationDestination(for: UUID.self) { wordID in
                    if let word = wordStore.word(for: wordID) {
                        WordDetailView(word: word)
                    }
                }
        }
        .overlay(alignment: .bottom) {
            let mascotState = MascotManager.shared.state
            if mascotState != .idle {
                // TODO: replace with quokka mascot artwork
                MascotView(state: mascotState, size: 60)
                    .padding(.bottom, 130)
                    .allowsHitTesting(false)
                    .transition(reduceMotion ? .opacity : .scale(scale: 0.5).combined(with: .opacity))
            }
        }
        .animation(reduceMotion ? .quokkaQuick : .quokkaSpring, value: MascotManager.shared.state)
        .onAppear {
            startSession()
            AffirmationStore.shared.refreshDismissState()
        }
        .onChange(of: scenePhase) { _, new in
            if new == .active {
                AffirmationStore.shared.refreshDismissState()
            }
        }
        .onChange(of: deepLinkState.pendingWordID) { _, wordID in
            if let wordID {
                navigationPath.append(wordID)
                deepLinkState.pendingWordID = nil
            }
        }
    }

    // MARK: - Session Control

    private func startSession() {
        guard sessionWord == nil && !showSummary else { return }
        sessionWord = wordStore.nextWordToLearn()
    }

    private func handleLearned() {
        sessionLearnedCount += 1
        MascotManager.shared.setState(.happy, duration: 0.8)
        Task { await NotificationScheduler.shared.reconcileAndReschedule() }
        advanceToNextWord()
    }

    private func handleReviewLater() {
        sessionReviewCount += 1
        Task { await NotificationScheduler.shared.reconcileAndReschedule() }
        advanceToNextWord()
    }

    private func advanceToNextWord() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        let next = wordStore.nextWordToLearn()
        withAnimation(reduceMotion ? .quokkaQuick : .quokkaGentle) {
            sessionWord = next
            if next == nil {
                showSummary = sessionLearnedCount > 0 || sessionReviewCount > 0
            }
        }
    }

    // MARK: - Content Router

    @ViewBuilder
    private var currentContent: some View {
        if let word = sessionWord {
            VStack(spacing: 0) {
                let store = AffirmationStore.shared
                if !store.isTodayDismissed, let aff = store.todayAffirmation {
                    AffirmationCardView(affirmation: aff) {
                        withAnimation(reduceMotion ? .quokkaQuick : .quokkaGentle) {
                            AffirmationStore.shared.dismissToday()
                        }
                    }
                    .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
                }
                WordDetailView(
                    word: word,
                    onLearned: handleLearned,
                    onReviewLater: handleReviewLater
                )
                .id(word.id)
                .transition(reduceMotion
                    ? .opacity
                    : .asymmetric(
                        insertion: .move(edge: .trailing).combined(with: .opacity),
                        removal: .move(edge: .leading).combined(with: .opacity)
                    )
                )
            }
            .animation(reduceMotion ? .quokkaQuick : .quokkaGentle,
                       value: AffirmationStore.shared.isTodayDismissed)
        } else if showSummary {
            sessionSummaryView
                .transition(.opacity)
        } else {
            allCaughtUpView
                .transition(.opacity)
        }
    }

    // MARK: - Session Summary

    private var sessionSummaryView: some View {
        VStack(spacing: 24) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 64))
                .foregroundStyle(Color.accentColor)
                .symbolRenderingMode(.hierarchical)

            Text("Session complete")
                .font(.title2.bold())

            VStack(spacing: 8) {
                if sessionLearnedCount > 0 {
                    Label(
                        "\(sessionLearnedCount) word\(sessionLearnedCount == 1 ? "" : "s") learned",
                        systemImage: "checkmark.circle.fill"
                    )
                    .foregroundStyle(.green)
                }
                if sessionReviewCount > 0 {
                    Label(
                        "\(sessionReviewCount) set to review later",
                        systemImage: "bookmark.fill"
                    )
                    .foregroundStyle(.orange)
                }
            }
            .font(.body)

            Button("Done") {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                withAnimation(.quokkaGentle) {
                    showSummary = false
                    sessionLearnedCount = 0
                    sessionReviewCount = 0
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .navigationTitle("Today")
        .navigationBarTitleDisplayMode(.large)
    }

    // MARK: - All Caught Up

    private var allCaughtUpView: some View {
        VStack(spacing: 20) {
            let store = AffirmationStore.shared
            if !store.isTodayDismissed, let aff = store.todayAffirmation {
                AffirmationCardView(affirmation: aff) {
                    withAnimation(reduceMotion ? .quokkaQuick : .quokkaGentle) {
                        AffirmationStore.shared.dismissToday()
                    }
                }
            }

            // TODO: replace with quokka mascot artwork
            MascotView(state: .sleepy, size: 80)
                .padding(.bottom, 8)

            Text("You're all caught up!")
                .font(.title2.bold())

            Text("All available words have been seen — more are on the way.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 48)

            if let nextDate = nextScheduledDate {
                CountdownView(target: nextDate)
                    .padding(.top, 4)
            }
        }
        .animation(reduceMotion ? .quokkaQuick : .quokkaGentle,
                   value: AffirmationStore.shared.isTodayDismissed)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .navigationTitle("Today")
        .navigationBarTitleDisplayMode(.large)
    }

    private var nextScheduledDate: Date? {
        let now = Date()
        return wordStore.words
            .compactMap { $0.notifiedAt }
            .filter { $0 > now }
            .min()
    }
}
