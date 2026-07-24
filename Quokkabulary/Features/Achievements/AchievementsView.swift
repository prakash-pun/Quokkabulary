import SwiftUI

struct AchievementsView: View {
    private let columns = [GridItem(.adaptive(minimum: 140, maximum: 200))]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(AchievementManager.shared.achievements) { achievement in
                    AchievementCard(achievement: achievement)
                }
            }
            .padding(16)
        }
        .navigationTitle("Achievements")
        .navigationBarTitleDisplayMode(.large)
        .background(Color(.systemGroupedBackground))
    }
}

private struct AchievementCard: View {
    let achievement: Achievement

    var body: some View {
        VStack(spacing: 10) {
            ZStack(alignment: .bottomTrailing) {
                Image(systemName: achievement.iconSymbol)
                    .font(.system(size: 36, weight: .semibold))
                    .foregroundStyle(achievement.isUnlocked ? Color("QuokkabularyPrimary") : .secondary)
                    .grayscale(achievement.isUnlocked ? 0 : 1)
                    .frame(width: 56, height: 56)

                if !achievement.isUnlocked {
                    Image(systemName: "lock.fill")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(4)
                        .background(.ultraThinMaterial, in: Circle())
                }
            }

            Text(achievement.title)
                .font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.center)
                .foregroundStyle(achievement.isUnlocked ? .primary : .secondary)

            Text(achievement.description)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            if let date = achievement.unlockedAt {
                Text(date, style: .date)
                    .font(.caption2)
                    .foregroundStyle(Color("QuokkabularyPrimary").opacity(0.8))
            } else {
                Text("Locked")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(.background)
                .shadow(color: .black.opacity(0.06), radius: 6, y: 2)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(
                            achievement.isUnlocked
                                ? Color("QuokkabularyPrimary").opacity(0.35)
                                : Color.clear,
                            lineWidth: 1.5
                        )
                )
        )
    }
}
