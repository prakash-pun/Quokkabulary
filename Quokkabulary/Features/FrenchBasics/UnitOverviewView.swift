import SwiftUI

// MARK: - Unit Progress Row
// Used as a list row label inside unit cards.

struct UnitProgressRow: View {
    let unit: String
    @Environment(WordStore.self) private var wordStore

    private var progress: (seen: Int, total: Int) { wordStore.unitProgress(for: unit) }

    private var unitLabel: String {
        switch unit {
        case "alphabet": return "Alphabet"
        case "numbers":  return "Numbers"
        default:         return unit.capitalized
        }
    }

    private var icon: String {
        switch unit {
        case "alphabet": return "character.book.closed.fill"
        case "numbers":  return "123.rectangle.fill"
        default:         return "square.grid.2x2.fill"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label(unitLabel, systemImage: icon)
                    .font(.body.weight(.medium))
                    .foregroundStyle(Color("QuokkabularyPrimary"))
                Spacer()
                Text("\(progress.seen) of \(progress.total)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            ProgressView(value: Double(progress.seen), total: max(1.0, Double(progress.total)))
                .tint(Color("QuokkabularyPrimary"))
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(unitLabel), \(progress.seen) of \(progress.total) completed")
    }
}

// MARK: - Unit Grid View

struct UnitGridView: View {
    let unit: String
    @Environment(WordStore.self) private var wordStore

    private var unitWords: [VocabWord] { wordStore.wordsInUnit(unit) }

    private var title: String {
        switch unit {
        case "alphabet": return "Alphabet"
        case "numbers":  return "Numbers"
        default:         return unit.capitalized
        }
    }

    private var subtitle: String {
        switch unit {
        case "alphabet": return "Tap any letter to practice it"
        case "numbers":  return "Tap any number to practice it"
        default:         return "Tap a tile to begin"
        }
    }

    private let columns = [GridItem(.adaptive(minimum: 76, maximum: 108), spacing: 12)]

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                tileStateLegend
                    .padding(.horizontal, 4)

                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(Array(unitWords.enumerated()), id: \.element.id) { index, word in
                        NavigationLink {
                            BeginnerLessonView(unitWords: unitWords, startingAt: index)
                        } label: {
                            UnitTileView(word: word)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(16)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.large)
        .safeAreaInset(edge: .top) {
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.vertical, 6)
                .background(.bar)
        }
    }

    private var tileStateLegend: some View {
        HStack(spacing: 18) {
            legendItem(
                color: Color(.secondarySystemBackground),
                border: true,
                label: "New"
            )
            legendItem(
                color: Color("QuokkabularyPrimary").opacity(0.18),
                border: false,
                label: "Seen"
            )
            legendItem(
                color: Color("QuokkabularyPrimary"),
                border: false,
                label: "Learned",
                textColor: .white
            )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func legendItem(
        color: Color,
        border: Bool,
        label: String,
        textColor: Color = Color("QuokkabularyPrimary")
    ) -> some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(color)
                .overlay {
                    if border {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .strokeBorder(Color("QuokkabularyPrimary").opacity(0.35), lineWidth: 1.5)
                    }
                }
                .frame(width: 24, height: 24)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Unit Tile View

struct UnitTileView: View {
    let word: VocabWord

    private enum TileState { case unseen, seen, learned }

    private var tileState: TileState {
        if word.learned           { return .learned }
        if word.notifiedAt != nil { return .seen }
        return .unseen
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(background)
                .overlay {
                    if tileState == .unseen {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(Color("QuokkabularyPrimary").opacity(0.35), lineWidth: 1.5)
                    }
                }
                .shadow(
                    color: tileState == .learned
                        ? Color("QuokkabularyPrimary").opacity(0.25)
                        : .clear,
                    radius: 6, x: 0, y: 3
                )

            Text(word.text)
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .foregroundStyle(letterColor)
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            if tileState == .learned {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(5)
            } else if tileState == .seen {
                Circle()
                    .fill(Color("QuokkabularyPrimary"))
                    .frame(width: 8, height: 8)
                    .padding(7)
            }
        }
        .frame(height: 80)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityAddTraits(.isButton)
    }

    private var background: Color {
        switch tileState {
        case .unseen:  return Color(.secondarySystemBackground)
        case .seen:    return Color("QuokkabularyPrimary").opacity(0.14)
        case .learned: return Color("QuokkabularyPrimary")
        }
    }

    private var letterColor: Color {
        switch tileState {
        case .unseen:  return Color("QuokkabularyPrimary").opacity(0.4)
        case .seen:    return Color("QuokkabularyPrimary")
        case .learned: return .white
        }
    }

    private var accessibilityLabel: String {
        let stateLabel: String
        switch tileState {
        case .unseen:  stateLabel = "not yet seen"
        case .seen:    stateLabel = "seen"
        case .learned: stateLabel = "learned"
        }
        return "\(word.text), \(stateLabel)"
    }
}
