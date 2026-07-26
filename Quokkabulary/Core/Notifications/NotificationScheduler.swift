import UserNotifications
import BackgroundTasks
import Foundation

final class NotificationScheduler {
    static let shared = NotificationScheduler()
    static let bgTaskIdentifier = "com.prakashpun.quokkabulary.refresh"

    private init() {}

    // MARK: - Background Task

    func registerBackgroundTask() {
        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: Self.bgTaskIdentifier,
            using: nil
        ) { [weak self] task in
            guard let self, let task = task as? BGAppRefreshTask else { return }
            handleBackgroundRefresh(task: task)
        }
    }

    private func handleBackgroundRefresh(task: BGAppRefreshTask) {
        scheduleNextBackgroundRefresh()
        task.expirationHandler = { task.setTaskCompleted(success: false) }
        Task {
            await scheduleNotifications()
            task.setTaskCompleted(success: true)
        }
    }

    func scheduleNextBackgroundRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: Self.bgTaskIdentifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 60 * 60)
        try? BGTaskScheduler.shared.submit(request)
    }

    // MARK: - Scheduling

    func scheduleNotifications() async {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized else { return }
        guard !UserDefaults.standard.bool(forKey: "notificationsPaused") else { return }

        let startHour = UserDefaults.standard.storedInt(forKey: "wakingStartHour", default: 8)
        let endHour   = UserDefaults.standard.storedInt(forKey: "wakingEndHour",   default: 22)
        let freqMins  = UserDefaults.standard.storedInt(forKey: "notificationFrequencyMinutes", default: 60)

        let pending = await center.pendingNotificationRequests()
        let slotsAvailable = max(0, 60 - pending.count)
        guard slotsAvailable > 0 else { return }

        // Build a set of already-occupied time slots so we never put two words at the same minute.
        // Without this guard, every app-foreground triggers another scheduling pass that collides
        // with the existing pending notifications, causing multiple banners to fire simultaneously.
        var occupiedSlots = Set<String>()
        for req in pending {
            if let trigger = req.trigger as? UNCalendarNotificationTrigger {
                let c = trigger.dateComponents
                if let y = c.year, let mo = c.month, let d = c.day,
                   let h = c.hour, let mi = c.minute {
                    occupiedSlots.insert("\(y)-\(mo)-\(d)-\(h)-\(mi)")
                }
            }
        }

        var wordQueue = WordStore.shared.nextWordsToNotify(count: slotsAvailable)
        guard !wordQueue.isEmpty else { return }

        let calendar = Calendar.current
        let now = Date()
        var scheduledCount = 0

        outer: for dayOffset in 0...1 {
            guard let dayStart = calendar.date(
                byAdding: .day, value: dayOffset,
                to: calendar.startOfDay(for: now)
            ) else { continue }

            var minuteOffset = startHour * 60
            while minuteOffset < endHour * 60 {
                guard scheduledCount < slotsAvailable, !wordQueue.isEmpty else { break outer }

                var comps = calendar.dateComponents([.year, .month, .day], from: dayStart)
                comps.hour   = minuteOffset / 60
                comps.minute = minuteOffset % 60
                comps.second = 0

                guard let fireDate = calendar.date(from: comps), fireDate > now else {
                    minuteOffset += freqMins
                    continue
                }

                // Skip this slot if a notification is already pending here
                let key = "\(comps.year ?? 0)-\(comps.month ?? 0)-\(comps.day ?? 0)-\(comps.hour ?? 0)-\(comps.minute ?? 0)"
                guard !occupiedSlots.contains(key) else {
                    minuteOffset += freqMins
                    continue
                }

                let word = wordQueue.removeFirst()
                await schedule(word: word, at: fireDate)
                WordStore.shared.markNotified(word.id, at: fireDate)
                scheduledCount += 1
                minuteOffset += freqMins
            }
        }
    }

    // Cancels notifications for words learned/snoozed in-app, then tops up open slots.
    // Call after every markLearned / markReviewLater action.
    func reconcileAndReschedule() async {
        let center = UNUserNotificationCenter.current()

        let pending = await center.pendingNotificationRequests()
        let staleIDs = pending.compactMap { req -> String? in
            guard let idStr = req.content.userInfo["wordID"] as? String,
                  let id = UUID(uuidString: idStr),
                  let word = WordStore.shared.word(for: id)
            else { return nil }
            return (word.learned || word.reviewAfter != nil) ? req.identifier : nil
        }
        if !staleIDs.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: staleIDs)
        }

        await scheduleNotifications()
    }

    private func schedule(word: VocabWord, at date: Date) async {
        let content = UNMutableNotificationContent()
        content.title = word.text
        content.body = "\(word.partOfSpeech) · \(word.definition)"
        content.sound = .default
        content.userInfo = ["wordID": word.id.uuidString]
        content.interruptionLevel = .active

        let comps = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute], from: date
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        let request = UNNotificationRequest(
            identifier: "word-\(word.id.uuidString)",
            content: content,
            trigger: trigger
        )
        try? await UNUserNotificationCenter.current().add(request)
    }
}

private extension UserDefaults {
    func storedInt(forKey key: String, default fallback: Int) -> Int {
        object(forKey: key) != nil ? integer(forKey: key) : fallback
    }
}
