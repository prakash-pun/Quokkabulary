import SwiftUI

@main
struct QuokkabularyApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @Environment(\.scenePhase) private var scenePhase

    private let wordStore = WordStore.shared
    private let deepLinkState = DeepLinkState.shared
    private let toastManager = ToastManager.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(wordStore)
                .environment(deepLinkState)
                .toastOverlay()
                .environment(toastManager)
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task { await NotificationScheduler.shared.scheduleNotifications() }
            NotificationScheduler.shared.scheduleNextBackgroundRefresh()
        }
    }
}
