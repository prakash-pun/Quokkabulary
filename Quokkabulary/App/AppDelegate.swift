import UIKit
import UserNotifications
import BackgroundTasks

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self

        // Register defaults so UserDefaults.integer(forKey:) returns sensible values
        // before the user has visited Settings
        UserDefaults.standard.register(defaults: [
            "wakingStartHour": 8,
            "wakingStartMinute": 0,
            "wakingEndHour": 22,
            "wakingEndMinute": 0,
            "notificationFrequencyMinutes": 60,
            "notificationsPaused": false
        ])

        // Must be called before end of application(_:didFinishLaunchingWithOptions:)
        NotificationScheduler.shared.registerBackgroundTask()
        return true
    }

    // Show banners even when the app is in the foreground
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }

    // Deep-link to the tapped word's detail view
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        if let idString = response.notification.request.content.userInfo["wordID"] as? String,
           let wordID = UUID(uuidString: idString) {
            DispatchQueue.main.async {
                DeepLinkState.shared.pendingWordID = wordID
            }
        }
        completionHandler()
    }
}
