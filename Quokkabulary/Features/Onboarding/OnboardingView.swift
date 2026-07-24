import SwiftUI

struct OnboardingView: View {
    @State private var currentPage = 0
    @AppStorage("onboardingComplete") private var onboardingComplete = false

    var body: some View {
        TabView(selection: $currentPage) {
            OnboardingPageView(
                symbolName: "book.fill",
                headline: "Learn a word every hour",
                message: "Quokkabulary delivers a fresh vocabulary word straight to you, one hour at a time.",
                onNext: advance
            )
            .tag(0)

            OnboardingPageView(
                symbolName: "bell.badge.fill",
                headline: "Tap it. Hear it. Learn it.",
                message: "We'll send you a new word each hour during your day. Tap the notification to see the full definition and hear it spoken aloud.",
                onNext: advance
            )
            .tag(1)

            NotificationPermissionView(onNext: advance)
                .tag(2)

            WakingHoursSetupView(onComplete: complete)
                .tag(3)
        }
        .tabViewStyle(.page)
        .indexViewStyle(.page(backgroundDisplayMode: .always))
        .ignoresSafeArea()
    }

    private func advance() {
        withAnimation {
            currentPage += 1
        }
    }

    private func complete() {
        onboardingComplete = true
    }
}

#Preview {
    OnboardingView()
}
