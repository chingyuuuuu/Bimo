
import Foundation
import UserNotifications

enum BimoNotificationManager {

    private static let notificationID =
        "bimo.focus.timer.finished"

    // 請求通知權限
    static func requestAuthorization() async -> Bool {

        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()

        switch settings.authorizationStatus {

        case .authorized, .provisional:
            return true

        case .notDetermined:
            do {
                return try await center.requestAuthorization(
                    options: [.alert, .sound]
                )
            } catch {
                print("Notification permission error: \(error)")
                return false
            }

        case .denied:
            return false

        @unknown default:
            return false
        }
    }

    // 計時器開始或恢復時安排通知
    static func scheduleCompletion(at endDate: Date) async {

        let center = UNUserNotificationCenter.current()

        let granted = await requestAuthorization()

        guard granted else {
            print("bimo: Notification permission not granted")
            return
        }

        let interval = endDate.timeIntervalSinceNow

        guard interval > 0 else {
            return
        }

        let content = UNMutableNotificationContent()
        content.title = "bimo"
        content.body = "專注時間結束！休息一下吧。"
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: max(1, interval),
            repeats: false
        )

        let request = UNNotificationRequest(
            identifier: notificationID,
            content: content,
            trigger: trigger
        )

        do {
            try await center.add(request)
            print("bimo: Completion notification scheduled")
        } catch {
            print("bimo: Scheduling failed: \(error)")
        }
    }

    // 暫停或重設時取消通知
    static func cancelCompletion() {

        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(
                withIdentifiers: [notificationID]
            )
    }
}
