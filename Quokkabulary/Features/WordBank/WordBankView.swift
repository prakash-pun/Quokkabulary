import SwiftUI

struct WordBankView: View {
    @Environment(WordStore.self) private var wordStore
    @Environment(ToastManager.self) private var toastManager
    @State private var searchText = ""
    @State private var isAddingWord = false

    private var filteredLearned: [VocabWord] {
        wordStore.learnedWords.filter { matches($0) }
    }

    private var filteredReview: [VocabWord] {
        wordStore.reviewWords.filter { matches($0) }
    }

    var body: some View {
        NavigationStack {
            List {
                if searchText.isEmpty {
                    Section {
                        StatsView()
                            .listRowBackground(Color.clear)
                            .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
                            .listRowSeparator(.hidden)
                    }
                    Section {
                        NavigationLink {
                            AchievementsView()
                        } label: {
                            Label("Achievements", systemImage: "trophy.fill")
                                .foregroundStyle(Color("QuokkabularyPrimary"))
                        }
                    }

                }
                if !filteredLearned.isEmpty {
                    Section {
                        ForEach(filteredLearned) { word in
                            wordRow(word)
                        }
                    } header: {
                        Text("Learned")
                    }
                }
                if !filteredReview.isEmpty {
                    Section {
                        ForEach(filteredReview) { word in
                            wordRow(word)
                        }
                    } header: {
                        Text("To Review")
                    }
                }
                if filteredLearned.isEmpty && filteredReview.isEmpty {
                    ContentUnavailableView(
                        searchText.isEmpty ? "Your word bank is empty" : "No results",
                        systemImage: searchText.isEmpty ? "books.vertical" : "magnifyingglass",
                        description: Text(
                            searchText.isEmpty
                                ? "Words you mark as Learned or Review Later will appear here."
                                : "Try a different search term."
                        )
                    )
                    .listRowBackground(Color.clear)
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Word Bank")
            .searchable(text: $searchText, prompt: "Search words")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isAddingWord = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $isAddingWord) {
                AddWordView()
                    .environment(wordStore)
                    .environment(toastManager)
            }
        }
    }

    @ViewBuilder
    private func wordRow(_ word: VocabWord) -> some View {
        NavigationLink {
            WordDetailView(word: word)
        } label: {
            VStack(alignment: .leading, spacing: 3) {
                Text(word.text)
                    .font(.body.weight(.medium))
                Text(word.partOfSpeech)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 2)
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            if !word.learned {
                Button {
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    toastManager.show("Learned: \(word.text)")
                    wordStore.markLearned(word)
                    let totalAfter = wordStore.totalLearned
                    let streakAfter = wordStore.currentStreak
                    Task { @MainActor in
                        try? await Task.sleep(for: .seconds(1.8))
                        AchievementManager.shared.checkProgress(totalLearned: totalAfter, streak: streakAfter)
                    }
                } label: {
                    Label("Learned", systemImage: "checkmark.circle.fill")
                }
                .tint(.green)
            }
        }
    }

    private func matches(_ word: VocabWord) -> Bool {
        searchText.isEmpty || word.text.localizedCaseInsensitiveContains(searchText)
    }
}
