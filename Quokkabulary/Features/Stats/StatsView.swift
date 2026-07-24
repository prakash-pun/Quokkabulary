import SwiftUI
import Charts

struct StatsView: View {
    @Environment(WordStore.self) private var wordStore

    private var tiers: (beginner: Int, intermediate: Int, advanced: Int) {
        wordStore.learnedByTier
    }

    private var thisWeekCount: Int {
        wordStore.weeklyLearned.reduce(0) { $0 + $1.count }
    }

    var body: some View {
        if wordStore.totalLearned == 0 {
            emptyState
        } else {
            statsContent
        }
    }

    // MARK: - Stats Content

    private var statsContent: some View {
        VStack(alignment: .leading, spacing: 20) {
            levelHeader
            statCards
            weeklyChart
            tierBreakdown
        }
        .padding(.vertical, 4)
    }

    // MARK: - Level Header

    private var levelHeader: some View {
        HStack(spacing: 14) {
            // TODO: replace with quokka mascot artwork
            MascotView(state: .idle, size: 48)

            VStack(alignment: .leading, spacing: 2) {
                Text(LevelInfo.current(for: wordStore.totalLearned).title)
                    .font(.title3.bold())
                    .foregroundStyle(Color("QuokkabularyPrimary"))
                Text("\(wordStore.totalLearned) words learned")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
    }

    // MARK: - Stat Cards

    private var statCards: some View {
        HStack(spacing: 10) {
            StatCardView(
                label: "Learned",
                value: "\(wordStore.totalLearned)",
                systemImage: "checkmark.seal.fill",
                color: Color.accentColor
            )
            StatCardView(
                label: "Streak",
                value: "\(wordStore.currentStreak)",
                systemImage: wordStore.currentStreak > 0 ? "flame.fill" : "flame",
                color: wordStore.currentStreak > 0 ? .orange : .secondary
            )
            StatCardView(
                label: "This week",
                value: "\(thisWeekCount)",
                systemImage: "calendar",
                color: Color("QuokkabularyPrimary")
            )
        }
    }

    // MARK: - Weekly Chart

    private var weeklyChart: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Last 7 Days")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .textCase(nil)

            Chart(wordStore.weeklyLearned) { stat in
                BarMark(
                    x: .value("Day", stat.dayLabel),
                    y: .value("Words", stat.count)
                )
                .foregroundStyle(Color("QuokkabularyPrimary"))
                .cornerRadius(4)
            }
            .chartYAxis {
                AxisMarks(values: .automatic(desiredCount: 3)) { _ in
                    AxisGridLine()
                    AxisValueLabel()
                }
            }
            .frame(height: 110)
        }
    }

    // MARK: - Tier Breakdown

    private var tierBreakdown: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("By Difficulty")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .textCase(nil)

            tierRow("Beginner", count: tiers.beginner, color: .green)
            Divider()
            tierRow("Intermediate", count: tiers.intermediate, color: .orange)
            Divider()
            tierRow("Advanced", count: tiers.advanced, color: .red)
        }
    }

    private func tierRow(_ label: String, count: Int, color: Color) -> some View {
        HStack(spacing: 10) {
            Circle()
                .fill(count > 0 ? color : Color.secondary.opacity(0.3))
                .frame(width: 8, height: 8)
            Text(label)
                .font(.subheadline)
            Spacer()
            Text("\(count)")
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(count > 0 ? .primary : .secondary)
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        HStack(spacing: 14) {
            // TODO: replace with quokka mascot artwork
            MascotView(state: .sleepy, size: 36)

            VStack(alignment: .leading, spacing: 2) {
                Text("No stats yet")
                    .font(.subheadline.weight(.semibold))
                Text("Learn your first word to start your streak")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(.vertical, 6)
    }
}

// MARK: - Stat Card

struct StatCardView: View {
    let label: String
    let value: String
    let systemImage: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: systemImage)
                .font(.caption.weight(.semibold))
                .foregroundStyle(color)
            Text(value)
                .font(.title2.bold())
                .foregroundStyle(.primary)
                .monospacedDigit()
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.quaternary.opacity(0.6), in: RoundedRectangle(cornerRadius: 12))
    }
}
