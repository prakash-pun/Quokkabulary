import SwiftUI

struct AddWordView: View {
    @Environment(WordStore.self) private var wordStore
    @Environment(ToastManager.self) private var toastManager
    @Environment(\.dismiss) private var dismiss

    // Search
    @State private var searchText = ""

    // Navigation — used to push an existing word's detail view
    @State private var navigationPath = NavigationPath()

    // State machine
    @State private var viewState: ViewState = .search
    @State private var lookupEntries: [DictionaryEntry] = []

    // Editable form fields (shared between API result and manual entry)
    @State private var formWord = ""
    @State private var formPhonetic = ""
    @State private var formPartOfSpeech = ""
    @State private var formDefinition = ""
    @State private var formExample = ""
    @State private var language = "en"
    @State private var selectedMeaningIndex = 0

    // Duplicate handling
    @State private var duplicateWord: VocabWord? = nil
    @State private var showDuplicateAlert = false

    private enum ViewState: Equatable {
        case search, loading, review, notFound, networkError, manual
    }

    private var allMeanings: [DictionaryEntry.Meaning] {
        lookupEntries.flatMap { $0.meanings }
    }

    private var isShowingForm: Bool {
        viewState == .review || viewState == .manual
    }

    private var isSaveEnabled: Bool {
        let word    = formWord.trimmingCharacters(in: .whitespacesAndNewlines)
        let pos     = formPartOfSpeech.trimmingCharacters(in: .whitespacesAndNewlines)
        let def     = formDefinition.trimmingCharacters(in: .whitespacesAndNewlines)
        let phonetic = formPhonetic.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !word.isEmpty && !pos.isEmpty && !def.isEmpty else { return false }
        // Manual entry also requires phonetic (API lookups may legitimately lack one)
        return viewState == .manual ? !phonetic.isEmpty : true
    }

    // MARK: - Body

    var body: some View {
        NavigationStack(path: $navigationPath) {
            Group {
                switch viewState {
                case .search:       searchContent
                case .loading:      loadingContent
                case .review:       reviewForm
                case .notFound:     notFoundContent
                case .networkError: networkErrorContent
                case .manual:       reviewForm
                }
            }
            .navigationTitle(navTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if isShowingForm {
                        Button("Save") { saveWord() }
                            .fontWeight(.semibold)
                            .disabled(!isSaveEnabled)
                    }
                }
            }
            .alert(
                "Already in Word Bank",
                isPresented: $showDuplicateAlert,
                presenting: duplicateWord
            ) { existing in
                Button("View Existing") { navigationPath.append(existing.id) }
                Button("Cancel", role: .cancel) {}
            } message: { existing in
                Text("\"\(existing.text)\" is already in your word bank.")
            }
            .navigationDestination(for: UUID.self) { wordID in
                if let word = wordStore.word(for: wordID) {
                    WordDetailView(word: word)
                }
            }
        }
    }

    private var navTitle: String {
        switch viewState {
        case .review:  "Review & Save"
        case .manual:  "Add Manually"
        default:       "Add Word"
        }
    }

    // MARK: - Search

    private var searchContent: some View {
        Form {
            Section {
                TextField("Enter a word…", text: $searchText)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .submitLabel(.search)
                    .onSubmit { lookUp() }
            }

            Section {
                Button {
                    lookUp()
                } label: {
                    Text("Look up")
                        .bold()
                        .frame(maxWidth: .infinity, alignment: .center)
                }
                .disabled(searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }

            Section {
                Button {
                    enterManually()
                } label: {
                    Text("Enter manually instead")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                }
            }
        }
    }

    // MARK: - Loading

    private var loadingContent: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.3)
            Text("Looking up \"\(searchText)\"…")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Review / Manual Form

    private var reviewForm: some View {
        Form {
            // Part-of-speech picker — only shown for API results with multiple meanings
            if viewState == .review && allMeanings.count > 1 {
                Section {
                    meaningPicker
                } header: {
                    Text("Choose definition")
                }
            }

            Section("Word") {
                TextField("Word", text: $formWord)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
            }

            Section("Phonetic") {
                TextField("/pho.nɛ.tɪk/", text: $formPhonetic)
                    .autocorrectionDisabled()
                    .font(.system(.body, design: .monospaced))
            }

            // Part of speech as a text field when: manual entry OR single API meaning
            if viewState == .manual || allMeanings.count <= 1 {
                Section("Part of speech") {
                    TextField("e.g. noun, verb, adjective", text: $formPartOfSpeech)
                        .autocorrectionDisabled()
                }
            }

            Section("Definition") {
                TextField("Enter the definition…", text: $formDefinition, axis: .vertical)
                    .lineLimit(3...8)
            }

            Section {
                TextField("Add an example sentence…", text: $formExample, axis: .vertical)
                    .lineLimit(2...6)
            } header: {
                Text("Example sentence (optional)")
            }

            Section {
                Picker("Language", selection: $language) {
                    Text("English").tag("en")
                    Text("Français (coming soon)").tag("fr")
                }
                .pickerStyle(.segmented)
                .onChange(of: language) { _, new in
                    if new != "en" { language = "en" }
                }
            } header: {
                Text("Language")
            }

            // Escape hatch: go back to search from review form
            if viewState == .review {
                Section {
                    Button {
                        withAnimation(.quokkaQuick) { viewState = .search }
                    } label: {
                        Text("Search again")
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .center)
                    }
                }
            }
        }
        .onChange(of: selectedMeaningIndex) { _, _ in
            updateFormFromMeaning()
        }
    }

    @ViewBuilder
    private var meaningPicker: some View {
        if allMeanings.count <= 4 {
            Picker("Part of speech", selection: $selectedMeaningIndex) {
                ForEach(allMeanings.indices, id: \.self) { i in
                    Text(allMeanings[i].partOfSpeech).tag(i)
                }
            }
            .pickerStyle(.segmented)
        } else {
            Picker("Part of speech", selection: $selectedMeaningIndex) {
                ForEach(allMeanings.indices, id: \.self) { i in
                    Text(allMeanings[i].partOfSpeech).tag(i)
                }
            }
            .pickerStyle(.menu)
        }
    }

    // MARK: - Error States

    private var notFoundContent: some View {
        VStack(spacing: 16) {
            ContentUnavailableView(
                "Word not found",
                systemImage: "questionmark.bubble",
                description: Text(
                    "We couldn't find \"\(searchText)\". Try a different spelling, or add it manually."
                )
            )

            Button("Add manually") { enterManually() }
                .buttonStyle(.borderedProminent)

            Button("Try a different word") {
                withAnimation(.quokkaQuick) { viewState = .search }
            }
            .foregroundStyle(.secondary)
            .padding(.top, 4)
        }
        .padding(.horizontal)
    }

    private var networkErrorContent: some View {
        VStack(spacing: 16) {
            ContentUnavailableView(
                "No internet connection",
                systemImage: "wifi.slash",
                description: Text("Try again when you're back online.")
            )

            Button("Try again") { lookUp() }
                .buttonStyle(.borderedProminent)

            Button("Enter manually instead") { enterManually() }
                .foregroundStyle(.secondary)
                .padding(.top, 4)
        }
        .padding(.horizontal)
    }

    // MARK: - Actions

    private func lookUp() {
        let word = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !word.isEmpty else { return }
        viewState = .loading

        Task {
            do {
                let entries = try await DictionaryLookupService.shared.lookup(word: word)
                await MainActor.run {
                    lookupEntries = entries
                    populateForm(word: word, entries: entries)
                    withAnimation(.quokkaQuick) { viewState = .review }
                }
            } catch let err as LookupError {
                await MainActor.run {
                    switch err {
                    case .wordNotFound:
                        withAnimation(.quokkaQuick) { viewState = .notFound }
                    case .networkFailure, .invalidResponse:
                        withAnimation(.quokkaQuick) { viewState = .networkError }
                    }
                }
            } catch {
                await MainActor.run {
                    withAnimation(.quokkaQuick) { viewState = .networkError }
                }
            }
        }
    }

    private func enterManually() {
        lookupEntries = []
        selectedMeaningIndex = 0
        formWord = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        formPhonetic = ""
        formPartOfSpeech = ""
        formDefinition = ""
        formExample = ""
        withAnimation(.quokkaQuick) { viewState = .manual }
    }

    private func populateForm(word: String, entries: [DictionaryEntry]) {
        formWord = word
        formPhonetic = entries.first?.primaryPhonetic ?? ""
        selectedMeaningIndex = 0
        updateFormFromMeaning()
    }

    private func updateFormFromMeaning() {
        guard !allMeanings.isEmpty, selectedMeaningIndex < allMeanings.count else { return }
        let meaning = allMeanings[selectedMeaningIndex]
        formPartOfSpeech = meaning.partOfSpeech
        formDefinition = meaning.definitions.first?.definition ?? ""
        formExample = meaning.definitions.first?.example ?? ""
    }

    private func saveWord() {
        let word = formWord.trimmingCharacters(in: .whitespacesAndNewlines)

        if let existing = wordStore.existingWord(matching: word) {
            duplicateWord = existing
            showDuplicateAlert = true
            return
        }

        let newWord = VocabWord(
            text: word,
            phonetic: formPhonetic.trimmingCharacters(in: .whitespacesAndNewlines),
            partOfSpeech: formPartOfSpeech.trimmingCharacters(in: .whitespacesAndNewlines),
            definition: formDefinition.trimmingCharacters(in: .whitespacesAndNewlines),
            example: formExample.trimmingCharacters(in: .whitespacesAndNewlines),
            language: language
        )

        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        wordStore.addUserWord(newWord)
        toastManager.show("Added: \(word)", icon: "plus.circle.fill", iconColor: .accentColor)
        dismiss()
    }
}
