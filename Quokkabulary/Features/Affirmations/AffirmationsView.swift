import SwiftUI

struct AffirmationsView: View {
    private var store: AffirmationStore { AffirmationStore.shared }

    @State private var isAdding = false
    @State private var editingAffirmation: Affirmation? = nil

    var body: some View {
        List {
            if store.affirmations.isEmpty {
                emptyState
            } else {
                ForEach(store.affirmations) { affirmation in
                    AffirmationRow(affirmation: affirmation)
                        .contentShape(Rectangle())
                        .onTapGesture { editingAffirmation = affirmation }
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                store.delete(affirmation)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                }
            }
        }
        .navigationTitle("My Affirmations")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { isAdding = true } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $isAdding) {
            AddAffirmationView()
        }
        .sheet(item: $editingAffirmation) { affirmation in
            AddAffirmationView(editing: affirmation)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 20) {
            MascotView(state: .idle, size: 64)
                .padding(.top, 40)

            Text("Add something that motivates you")
                .font(.title3.bold())
                .multilineTextAlignment(.center)

            Text("A quote, a reminder, anything that resonates.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button {
                isAdding = true
            } label: {
                Label("Add affirmation", systemImage: "plus")
                    .frame(maxWidth: 280)
            }
            .buttonStyle(.borderedProminent)
            .padding(.top, 8)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 32)
        .padding(.bottom, 40)
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
    }
}

private struct AffirmationRow: View {
    let affirmation: Affirmation

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(affirmation.text)
                    .font(.body)
                    .lineLimit(3)
                    .foregroundStyle(.primary)

                if let attribution = affirmation.attribution {
                    Text(attribution)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Text(affirmation.dateAdded, style: .date)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }

            Spacer(minLength: 0)

            if affirmation.link != nil {
                Image(systemName: "link")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.top, 2)
            }
        }
        .padding(.vertical, 2)
    }
}
