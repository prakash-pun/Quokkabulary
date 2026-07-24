import SwiftUI

struct AddAffirmationView: View {
    private var store: AffirmationStore { AffirmationStore.shared }
    @Environment(\.dismiss) private var dismiss

    let editing: Affirmation?

    @State private var text: String
    @State private var author: String
    @State private var source: String
    @State private var link: String

    init(editing: Affirmation? = nil) {
        self.editing = editing
        _text   = State(initialValue: editing?.text   ?? "")
        _author = State(initialValue: editing?.author ?? "")
        _source = State(initialValue: editing?.source ?? "")
        _link   = State(initialValue: editing?.link   ?? "")
    }

    private var isSaveEnabled: Bool {
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextEditor(text: $text)
                        .frame(minHeight: 100)
                } header: {
                    Text("Affirmation")
                } footer: {
                    Text("Required. A quote, a reminder, your own words — anything that resonates.")
                }

                Section {
                    TextField("Author (optional)", text: $author)
                    TextField("Source (optional)", text: $source)
                        .autocorrectionDisabled()
                    TextField("Link (optional)", text: $link)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                }

                if editing != nil {
                    Section {
                        Button(role: .destructive) {
                            if let a = editing {
                                store.delete(a)
                                dismiss()
                            }
                        } label: {
                            Text("Delete affirmation")
                                .frame(maxWidth: .infinity, alignment: .center)
                        }
                    }
                }
            }
            .navigationTitle(editing == nil ? "New Affirmation" : "Edit Affirmation")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .fontWeight(.semibold)
                        .disabled(!isSaveEnabled)
                }
            }
        }
    }

    private func save() {
        let trimmedText   = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedAuthor = author.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedSource = source.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalizedURL = normalizeLink(link)

        if let existing = editing {
            var updated = existing
            updated.text   = trimmedText
            updated.author = trimmedAuthor.isEmpty ? nil : trimmedAuthor
            updated.source = trimmedSource.isEmpty ? nil : trimmedSource
            updated.link   = normalizedURL
            store.update(updated)
        } else {
            store.add(Affirmation(
                text:   trimmedText,
                author: trimmedAuthor.isEmpty ? nil : trimmedAuthor,
                source: trimmedSource.isEmpty ? nil : trimmedSource,
                link:   normalizedURL
            ))
        }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        dismiss()
    }

    /// Prepends "https://" if the user typed a bare domain without a scheme.
    private func normalizeLink(_ raw: String) -> String? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let lower = trimmed.lowercased()
        if lower.hasPrefix("http://") || lower.hasPrefix("https://") { return trimmed }
        return "https://" + trimmed
    }
}
