import SwiftUI

struct FrenchHomeView: View {
    @Environment(WordStore.self) private var wordStore

    private var alphabetProgress: (seen: Int, total: Int) { wordStore.unitProgress(for: "alphabet") }
    private var numbersProgress:  (seen: Int, total: Int) { wordStore.unitProgress(for: "numbers") }
    private var totalSeen:  Int { alphabetProgress.seen  + numbersProgress.seen }
    private var totalItems: Int { alphabetProgress.total + numbersProgress.total }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 28) {
                    welcomeBanner
                    unitsSection
                }
                .padding(.bottom, 32)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("French")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    // MARK: - Welcome Banner

    private var welcomeBanner: some View {
        ZStack(alignment: .leading) {
            LinearGradient(
                colors: [
                    Color("QuokkabularyPrimary"),
                    Color("QuokkabularyPrimary").opacity(0.78)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Decorative large flag, clipped to the card
            Text("🇫🇷")
                .font(.system(size: 120))
                .opacity(0.18)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.trailing, -10)

            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Bienvenue !")
                        .font(.title.bold())
                        .foregroundStyle(.white)

                    Text(totalSeen == 0
                         ? "Start learning French basics"
                         : "\(totalSeen) of \(totalItems) basics explored")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.88))

                    ProgressView(value: Double(totalSeen), total: max(1, Double(totalItems)))
                        .tint(.white)
                        .padding(.top, 4)
                }
                Spacer()
            }
            .padding(22)
        }
        .frame(height: 148)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: Color("QuokkabularyPrimary").opacity(0.3), radius: 12, x: 0, y: 6)
        .padding(.horizontal, 20)
        .padding(.top, 4)
    }

    // MARK: - Units Section

    private var unitsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Units")
                .font(.title3.bold())
                .padding(.horizontal, 20)

            unitCard(
                unit: "alphabet",
                icon: "a.circle.fill",
                subtitle: "26 letters of the French alphabet",
                progress: alphabetProgress
            )

            unitCard(
                unit: "numbers",
                icon: "number.circle.fill",
                subtitle: "Count from one to ten in French",
                progress: numbersProgress
            )
        }
    }

    @ViewBuilder
    private func unitCard(
        unit: String,
        icon: String,
        subtitle: String,
        progress: (seen: Int, total: Int)
    ) -> some View {
        let label = unit == "alphabet" ? "Alphabet" : "Numbers"
        let pct = progress.total > 0 ? Double(progress.seen) / Double(progress.total) : 0
        let isComplete = progress.seen == progress.total && progress.total > 0

        NavigationLink {
            UnitGridView(unit: unit)
        } label: {
            HStack(spacing: 16) {
                // Icon bubble
                ZStack {
                    Circle()
                        .fill(Color("QuokkabularyPrimary").opacity(0.12))
                        .frame(width: 56, height: 56)
                    Image(systemName: isComplete ? "checkmark.circle.fill" : icon)
                        .font(.system(size: 26, weight: .semibold))
                        .foregroundStyle(isComplete ? .green : Color("QuokkabularyPrimary"))
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(label)
                            .font(.headline)
                            .foregroundStyle(.primary)
                        Spacer()
                        Text("\(progress.seen)/\(progress.total)")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    ProgressView(value: pct)
                        .tint(isComplete ? .green : Color("QuokkabularyPrimary"))
                        .padding(.top, 2)
                }
            }
            .padding(18)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .shadow(color: .black.opacity(0.05), radius: 6, x: 0, y: 3)
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 20)
    }
}

#Preview {
    FrenchHomeView()
        .environment(WordStore.shared)
        .environment(ToastManager.shared)
}
