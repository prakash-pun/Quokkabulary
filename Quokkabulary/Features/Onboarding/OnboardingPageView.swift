import SwiftUI

struct OnboardingPageView: View {
    let symbolName: String
    let headline: String
    let message: String
    let onNext: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            Image(systemName: symbolName)
                .font(.system(size: 88))
                .foregroundStyle(Color.accentColor)
                .symbolRenderingMode(.hierarchical)
                .padding(.bottom, 40)

            Text(headline)
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
                .padding(.bottom, 16)

            Text(message)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)

            Spacer()

            Button("Continue", action: onNext)
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding(.horizontal, 40)
                .padding(.bottom, 60)
        }
    }
}

#Preview {
    OnboardingPageView(
        symbolName: "book.fill",
        headline: "Learn a word every hour",
        message: "Quokkabulary delivers a fresh vocabulary word straight to you, one hour at a time.",
        onNext: {}
    )
}
