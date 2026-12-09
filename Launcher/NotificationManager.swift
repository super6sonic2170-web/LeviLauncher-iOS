import Foundation
import UIKit
import UserNotifications

/// Notification manager for 7-day cert expiration warnings and JIT reminders
class NotificationManager {
    static let shared = NotificationManager()

    func requestAuthorization() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if granted {
                print("[NotificationManager] Notification permission granted.")
            } else if let error = error {
                print("[NotificationManager] Notification permission error: \(error.localizedDescription)")
            }
        }
    }

    func scheduleCertificateExpiryWarning(expiryDate: Date) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["cert_expiry_24h", "cert_expiry_2h"])

        let trigger24h = UNTimeIntervalNotificationTrigger(timeInterval: expiryDate.timeIntervalSinceNow - 86400, repeats: false)
        let content24h = UNMutableNotificationContent()
        content24h.title = "Side-loading Certificate Expiring"
        content24h.body = "Your .p12 certificate expires in 24 hours. Re-sign LeviLauncher to keep playing."
        content24h.sound = .default

        let request24h = UNNotificationRequest(identifier: "cert_expiry_24h", content: content24h, trigger: trigger24h)
        center.add(request24h)

        let trigger2h = UNTimeIntervalNotificationTrigger(timeInterval: expiryDate.timeIntervalSinceNow - 7200, repeats: false)
        let content2h = UNMutableNotificationContent()
        content2h.title = "Certificate Expiring Very Soon!"
        content2h.body = "Your .p12 certificate expires in 2 hours. Re-sign immediately."
        content2h.sound = .default

        let request2h = UNNotificationRequest(identifier: "cert_expiry_2h", content: content2h, trigger: trigger2h)
        center.add(request2h)
    }

    func scheduleJITReminder() {
        let content = UNMutableNotificationContent()
        content.title = "JIT Debugging Reminder"
        content.body = "Minecraft requires JIT to run. Tap here or StikDebug to enable JIT."
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 5.0, repeats: false)
        let request = UNNotificationRequest(identifier: "jit_reminder", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }
}
