//
//  Store.swift
//  BroodyFlow
//
//  App-wide observable state: clutches, reminders, history + persistence.
//  MVVM: every data-driven view reads/writes through this single source.
//

import Foundation
import SwiftUI
import Combine

final class Store: ObservableObject {

    @Published var clutches: [Clutch] = [] { didSet { saveClutches() } }
    @Published var reminders: [ReminderItem] = [] { didSet { saveReminders() } }
    @Published var history: [HistoryEvent] = [] { didSet { saveHistory() } }

    private let kClutches = "bf.clutches.v1"
    private let kReminders = "bf.reminders.v1"
    private let kHistory = "bf.history.v1"

    init() {
        load()
    }

    // MARK: - Persistence

    private func load() {
        let d = UserDefaults.standard
        if let data = d.data(forKey: kClutches),
           let decoded = try? JSONDecoder().decode([Clutch].self, from: data) {
            clutches = decoded
        }
        if let data = d.data(forKey: kReminders),
           let decoded = try? JSONDecoder().decode([ReminderItem].self, from: data) {
            reminders = decoded
        }
        if let data = d.data(forKey: kHistory),
           let decoded = try? JSONDecoder().decode([HistoryEvent].self, from: data) {
            history = decoded
        }
    }

    private func saveClutches() {
        if let data = try? JSONEncoder().encode(clutches) {
            UserDefaults.standard.set(data, forKey: kClutches)
        }
    }
    private func saveReminders() {
        if let data = try? JSONEncoder().encode(reminders) {
            UserDefaults.standard.set(data, forKey: kReminders)
        }
    }
    private func saveHistory() {
        if let data = try? JSONEncoder().encode(history) {
            UserDefaults.standard.set(data, forKey: kHistory)
        }
    }

    // MARK: - Clutch CRUD

    func addClutch(_ clutch: Clutch) {
        var c = clutch
        if c.eggs.isEmpty {
            c.eggs = (1...max(1, c.eggsCount)).map { Egg(number: $0) }
        }
        clutches.insert(c, at: 0)
        log("New clutch started", clutch: c, icon: "flame.fill")
        // Auto-schedule the key reminders for this clutch.
        NotificationManager.shared.scheduleClutchReminders(for: c, store: self)
    }

    func update(_ id: UUID, _ change: (inout Clutch) -> Void) {
        guard let idx = clutches.firstIndex(where: { $0.id == id }) else { return }
        change(&clutches[idx])
    }

    func clutch(_ id: UUID) -> Clutch? {
        clutches.first(where: { $0.id == id })
    }

    func binding(_ id: UUID) -> Binding<Clutch>? {
        guard let idx = clutches.firstIndex(where: { $0.id == id }) else { return nil }
        return Binding(
            get: { self.clutches[idx] },
            set: { self.clutches[idx] = $0 }
        )
    }

    func deleteClutch(_ id: UUID) {
        if let c = clutch(id) {
            log("Clutch deleted", clutch: c, icon: "trash.fill")
            NotificationManager.shared.cancelClutchReminders(clutchID: id)
            reminders.removeAll { $0.clutchID == id }
        }
        clutches.removeAll { $0.id == id }
    }

    func duplicateClutch(_ id: UUID) {
        guard let c = clutch(id) else { return }
        var copy = c
        copy.id = UUID()
        copy.title = c.title + " (copy)"
        copy.startDate = Date()
        copy.status = .sitting
        copy.hatch = nil
        copy.approval = nil
        copy.integration = nil
        copy.broodyChecks = []
        copy.careLogs = []
        copy.candlingLogs = []
        copy.lockdown = Lockdown()
        copy.eggs = (1...max(1, c.eggsCount)).map { Egg(number: $0) }
        clutches.insert(copy, at: 0)
        log("Clutch duplicated", clutch: copy, icon: "plus.square.on.square")
    }

    // MARK: - Hen names (derived from clutches)

    var henNames: [String] {
        Array(Set(clutches.map { $0.henID }.filter { !$0.isEmpty })).sorted()
    }

    // MARK: - History

    func log(_ text: String, clutch: Clutch, icon: String) {
        let e = HistoryEvent(clutchTitle: clutch.title, text: text, icon: icon)
        history.insert(e, at: 0)
        if history.count > 200 { history.removeLast(history.count - 200) }
    }

    func logText(_ text: String, title: String, icon: String) {
        let e = HistoryEvent(clutchTitle: title, text: text, icon: icon)
        history.insert(e, at: 0)
        if history.count > 200 { history.removeLast(history.count - 200) }
    }

    // MARK: - Reminders

    func addReminder(_ r: ReminderItem) {
        reminders.insert(r, at: 0)
        if r.enabled {
            NotificationManager.shared.schedule(reminder: r)
        }
    }

    func toggleReminder(_ id: UUID) {
        guard let idx = reminders.firstIndex(where: { $0.id == id }) else { return }
        reminders[idx].enabled.toggle()
        let r = reminders[idx]
        if r.enabled {
            NotificationManager.shared.schedule(reminder: r)
        } else {
            NotificationManager.shared.cancel(id: r.id)
        }
    }

    func deleteReminder(_ id: UUID) {
        NotificationManager.shared.cancel(id: id)
        reminders.removeAll { $0.id == id }
    }

    // MARK: - Analytics

    var activeClutches: [Clutch] { clutches.filter { $0.isActive } }

    /// Average hatch % across completed clutches with a recorded hatch.
    var averageHatchRate: Double {
        let done = clutches.compactMap { $0.hatch != nil ? $0 : nil }
        guard !done.isEmpty else { return 0 }
        return done.map { $0.hatchRate }.reduce(0, +) / Double(done.count)
    }

    var totalChicks: Int {
        clutches.compactMap { $0.hatch?.chicksHatched }.reduce(0, +)
    }

    var totalEggsSet: Int {
        clutches.map { $0.eggsCount }.reduce(0, +)
    }

    /// Average broody reliability from latest checks.
    var henReliability: Double {
        let withChecks = clutches.filter { !$0.broodyChecks.isEmpty }
        guard !withChecks.isEmpty else { return 0 }
        return withChecks.map { $0.broodyConfidence }.reduce(0, +) / Double(withChecks.count)
    }

    /// How many active clutches got a care log today (off-nest watch).
    var careOnTrackToday: Int {
        let cal = Calendar.current
        return activeClutches.filter { c in
            c.careLogs.contains { cal.isDateInToday($0.date) }
        }.count
    }

    // MARK: - Sample data

    func makeSampleClutch() -> Clutch {
        var c = Clutch(title: "Henrietta's Spring Clutch",
                       henID: "Henrietta",
                       species: .chicken,
                       eggsCount: 8,
                       startDate: Calendar.current.date(byAdding: .day, value: -14, to: Date()) ?? Date(),
                       nestLabel: "Corner box A")
        c.priority = .high
        c.eggs = (1...8).map { n in
            var e = Egg(number: n)
            e.status = n <= 6 ? .live : .clear
            e.marked = "•"
            return e
        }
        c.broodyChecks = [BroodyCheck(staysOnNest: true, puffsGrowls: true, offNestMinutes: 12, commitment: 5)]
        c.candlingLogs = [
            CandlingLog(day: 7, eggNumber: 7, result: .clear, remove: true),
            CandlingLog(day: 14, eggNumber: 8, result: .clear, remove: true)
        ]
        c.careLogs = [CareLog(offNestBreak: true, foodWater: true, dustBath: true, droppings: true, note: "Off nest 10 min")]
        c.notes = "Day 14 — candled, removed 2 clears. 6 live eggs under hen."
        return c
    }
}

// MARK: - App settings (theme + preferences)

final class AppSettings: ObservableObject {

    @AppStorage("themePreference") var themeRaw: String = AppTheme.system.rawValue {
        didSet { objectWillChange.send() }
    }
    @AppStorage("notificationsEnabled") var notificationsEnabled: Bool = true {
        didSet { objectWillChange.send() }
    }
    @AppStorage("hapticsEnabled") var hapticsEnabled: Bool = true {
        didSet { objectWillChange.send() }
    }
    @AppStorage("useCelsius") var useCelsius: Bool = true {
        didSet { objectWillChange.send() }
    }
    @AppStorage("reminderHour") var reminderHour: Int = 8 {
        didSet { objectWillChange.send() }
    }
    @AppStorage("defaultSpecies") var defaultSpeciesRaw: String = Species.chicken.rawValue {
        didSet { objectWillChange.send() }
    }

    var theme: AppTheme {
        get { AppTheme(rawValue: themeRaw) ?? .system }
        set { themeRaw = newValue.rawValue }
    }

    var defaultSpecies: Species {
        get { Species(rawValue: defaultSpeciesRaw) ?? .chicken }
        set { defaultSpeciesRaw = newValue.rawValue }
    }

    func haptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        guard hapticsEnabled else { return }
        let gen = UIImpactFeedbackGenerator(style: style)
        gen.impactOccurred()
    }

    func notify(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        guard hapticsEnabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(type)
    }
}
