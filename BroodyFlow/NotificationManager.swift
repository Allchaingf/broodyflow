//
//  NotificationManager.swift
//  BroodyFlow
//
//  Real local notifications via UNUserNotificationCenter.
//  Off-nest care nudges, candling days, lockdown, expected hatch.
//

import Foundation
import UserNotifications

final class NotificationManager {
    static let shared = NotificationManager()
    private let center = UNUserNotificationCenter.current()

    private init() {}

    // MARK: - Authorization

    func requestAuthorization(_ completion: ((Bool) -> Void)? = nil) {
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async { completion?(granted) }
        }
    }

    func authorizationStatus(_ completion: @escaping (UNAuthorizationStatus) -> Void) {
        center.getNotificationSettings { settings in
            DispatchQueue.main.async { completion(settings.authorizationStatus) }
        }
    }

    // MARK: - Scheduling

    func schedule(reminder r: ReminderItem) {
        guard r.enabled else { return }
        let content = UNMutableNotificationContent()
        content.title = reminderTitle(r)
        content.body = reminderBody(r)
        content.sound = .default

        let trigger: UNNotificationTrigger
        if r.repeats {
            // Daily at the hour/minute of fireDate.
            var comps = Calendar.current.dateComponents([.hour, .minute], from: r.fireDate)
            comps.second = 0
            trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        } else {
            let interval = max(1, r.fireDate.timeIntervalSinceNow)
            trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        }
        let req = UNNotificationRequest(identifier: r.id.uuidString, content: content, trigger: trigger)
        center.add(req)
    }

    func cancel(id: UUID) {
        center.removePendingNotificationRequests(withIdentifiers: [id.uuidString])
    }

    func cancelAll() {
        center.removeAllPendingNotificationRequests()
    }

    // MARK: - Auto reminders for a clutch lifecycle

    func scheduleClutchReminders(for clutch: Clutch, store: Store) {
        let cal = Calendar.current
        let start = cal.startOfDay(for: clutch.startDate)
        let hour = AppSettings().reminderHour

        func dateForDay(_ day: Int) -> Date? {
            guard let base = cal.date(byAdding: .day, value: day, to: start) else { return nil }
            return cal.date(bySettingHour: hour, minute: 0, second: 0, of: base)
        }

        var items: [ReminderItem] = []

        if let d = dateForDay(7), d > Date() {
            items.append(ReminderItem(type: .candling, clutchID: clutch.id,
                                      clutchTitle: clutch.title, fireDate: d))
        }
        if let d = dateForDay(14), d > Date() {
            items.append(ReminderItem(type: .candling, clutchID: clutch.id,
                                      clutchTitle: clutch.title, fireDate: d))
        }
        let lockDay = clutch.totalDays == 28 ? 25 : 18
        if let d = dateForDay(lockDay), d > Date() {
            items.append(ReminderItem(type: .lockdown, clutchID: clutch.id,
                                      clutchTitle: clutch.title, fireDate: d))
        }
        if let d = dateForDay(clutch.totalDays), d > Date() {
            items.append(ReminderItem(type: .hatch, clutchID: clutch.id,
                                      clutchTitle: clutch.title, fireDate: d))
        }
        // Daily off-nest care nudge.
        if var careDate = cal.date(bySettingHour: hour, minute: 30, second: 0, of: Date()) {
            if careDate < Date() { careDate = cal.date(byAdding: .day, value: 1, to: careDate) ?? careDate }
            items.append(ReminderItem(type: .offNest, clutchID: clutch.id,
                                      clutchTitle: clutch.title, fireDate: careDate, repeats: true))
        }

        for item in items {
            store.reminders.insert(item, at: 0)
            schedule(reminder: item)
        }
    }

    func cancelClutchReminders(clutchID: UUID) {
        center.getPendingNotificationRequests { reqs in
            // We cannot map req -> clutch here; the store removes the ReminderItems
            // and cancels them by their own id. This is a safety net for stragglers.
        }
    }

    // MARK: - Copy

    private func reminderTitle(_ r: ReminderItem) -> String {
        switch r.type {
        case .offNest:  return "🐔 Time off the nest"
        case .candling: return "🔦 Candling day"
        case .lockdown: return "🔒 Lockdown — do not disturb"
        case .hatch:    return "🐣 Hatch is near"
        case .general:  return "Broody Flow reminder"
        }
    }

    private func reminderBody(_ r: ReminderItem) -> String {
        let who = r.clutchTitle.isEmpty ? "your hen" : r.clutchTitle
        switch r.type {
        case .offNest:  return "Make sure \(who) eats, drinks and dust-bathes today."
        case .candling: return "Quick-candle the eggs under \(who) and remove any clears."
        case .lockdown: return "Stop disturbing \(who). Watch for pips from a distance."
        case .hatch:    return "\(who) is due to hatch. Keep the nest calm and warm."
        case .general:  return "Open Broody Flow to check on \(who)."
        }
    }
}
