//
//  Models.swift
//  BroodyFlow
//
//  All Codable data structures for the natural broody-hatch engine.
//

import Foundation
import SwiftUI

// MARK: - Species

enum Species: String, Codable, CaseIterable, Identifiable {
    case chicken, duck, other
    var id: String { rawValue }
    var label: String {
        switch self {
        case .chicken: return "Chicken"
        case .duck:    return "Duck"
        case .other:   return "Other"
        }
    }
    /// Total incubation days under the hen.
    var incubationDays: Int {
        switch self {
        case .chicken: return 21
        case .duck:    return 28
        case .other:   return 21
        }
    }
    var short: String { "\(incubationDays)d" }
}

// MARK: - Clutch status

enum ClutchStatus: String, Codable, CaseIterable, Identifiable {
    case sitting       // incubating, before lockdown
    case lockdown      // day 18+, do not disturb
    case hatching      // pips seen
    case hatched       // chicks out
    case brooding      // hen raising chicks
    case completed     // archived done
    case abandoned     // hen quit

    var id: String { rawValue }
    var label: String {
        switch self {
        case .sitting:   return "Sitting"
        case .lockdown:  return "Lockdown"
        case .hatching:  return "Hatching"
        case .hatched:   return "Hatched"
        case .brooding:  return "Brooding"
        case .completed: return "Completed"
        case .abandoned: return "Abandoned"
        }
    }
    var color: Color {
        switch self {
        case .sitting:   return BF.primary
        case .lockdown:  return BF.action
        case .hatching:  return BF.statusAttn
        case .hatched:   return BF.live
        case .brooding:  return BF.live
        case .completed: return BF.textMuted
        case .abandoned: return BF.danger
        }
    }
    var icon: String {
        switch self {
        case .sitting:   return "flame.fill"
        case .lockdown:  return "lock.fill"
        case .hatching:  return "sparkles"
        case .hatched:   return "checkmark.seal.fill"
        case .brooding:  return "leaf.fill"
        case .completed: return "checkmark.circle.fill"
        case .abandoned: return "xmark.circle.fill"
        }
    }
}

enum Priority: String, Codable, CaseIterable, Identifiable {
    case low, normal, high
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
    var color: Color {
        switch self {
        case .low:    return BF.textMuted
        case .normal: return BF.primary
        case .high:   return BF.danger
        }
    }
}

// MARK: - Egg

enum EggStatus: String, Codable, CaseIterable, Identifiable {
    case unknown    // not yet candled
    case live       // developing
    case clear      // infertile / no development
    case dead       // quit / early death
    case removed    // taken out from under hen
    case hatched

    var id: String { rawValue }
    var label: String {
        switch self {
        case .unknown: return "Unknown"
        case .live:    return "Live"
        case .clear:   return "Clear (infertile)"
        case .dead:    return "Dead / quit"
        case .removed: return "Removed"
        case .hatched: return "Hatched"
        }
    }
    var short: String {
        switch self {
        case .unknown: return "?"
        case .live:    return "Live"
        case .clear:   return "Clear"
        case .dead:    return "Dead"
        case .removed: return "Out"
        case .hatched: return "Chick"
        }
    }
    var color: Color {
        switch self {
        case .unknown: return BF.textMuted
        case .live:    return BF.live
        case .clear:   return BF.danger
        case .dead:    return BF.danger
        case .removed: return BF.textMuted
        case .hatched: return BF.primary
        }
    }
}

struct Egg: Identifiable, Codable, Hashable {
    var id = UUID()
    var number: Int
    var status: EggStatus = .unknown
    var marked: String = ""        // pencil mark / position
    var note: String = ""
}

// MARK: - Logs (nested in a clutch)

struct BroodyCheck: Identifiable, Codable, Hashable {
    var id = UUID()
    var date = Date()
    var staysOnNest: Bool = true
    var puffsGrowls: Bool = true
    var offNestMinutes: Int = 15
    var commitment: Int = 3        // 1...5
}

struct CareLog: Identifiable, Codable, Hashable {
    var id = UUID()
    var date = Date()
    var offNestBreak: Bool = true
    var foodWater: Bool = true
    var dustBath: Bool = false
    var droppings: Bool = true     // big broody dropping seen = good
    var note: String = ""
}

struct CandlingLog: Identifiable, Codable, Hashable {
    var id = UUID()
    var date = Date()
    var day: Int
    var eggNumber: Int
    var result: EggStatus = .live
    var remove: Bool = false
}

struct NestMarkup: Identifiable, Codable, Hashable {
    var id = UUID()
    var date = Date()
    var caption: String = ""
    var severity: Int = 1          // 1...5
    var areaNote: String = ""
    var imageName: String? = nil
}

struct FosterAdd: Identifiable, Codable, Hashable {
    var id = UUID()
    var date = Date()
    var type: String = "Eggs"      // Eggs / Chicks
    var count: Int = 1
    var atNight: Bool = true
    var matchDay: Int = 0
}

struct SafetyLog: Identifiable, Codable, Hashable {
    var id = UUID()
    var date = Date()
    var nestSecure: Bool = true
    var nightLock: Bool = true
    var riskSource: String = ""
    var action: String = ""
}

struct HealthLog: Identifiable, Codable, Hashable {
    var id = UUID()
    var date = Date()
    var weightTrend: String = "Stable"   // Up / Stable / Down
    var nestMites: Bool = false
    var stillBroody: Bool = false
    var action: String = ""
}

struct HatchResult: Codable, Hashable {
    var chicksHatched: Int = 0
    var unhatched: Int = 0
    var assisted: Bool = false
    var date = Date()
}

struct Integration: Codable, Hashable {
    var chicks: Int = 0
    var protectedArea: Bool = true
    var chickFeed: Bool = true
    var lowWaterer: Bool = true
    var flockRisk: Int = 2               // 1...5
    var note: String = ""
}

struct Lockdown: Codable, Hashable {
    var started: Bool = false
    var startDay: Int = 18
    var doNotDisturb: Bool = true
    var firstPip: Bool = false
    var humidityNote: String = ""
    var startedDate: Date? = nil
}

struct Approval: Codable, Hashable {
    var reviewer: String = ""
    var result: String = "Successful"
    var comment: String = ""
    var signaturePoints: [CGPointCodable] = []
    var date = Date()
    var approved: Bool = false
}

/// Codable wrapper for CGPoint so signature strokes persist.
struct CGPointCodable: Codable, Hashable {
    var x: CGFloat
    var y: CGFloat
    init(_ p: CGPoint) { x = p.x; y = p.y }
    var cg: CGPoint { CGPoint(x: x, y: y) }
}

// MARK: - Milestones

enum MilestoneKind: String, Codable {
    case start, candle1, candle2, lockdown, hatch

    var title: String {
        switch self {
        case .start:    return "Set on eggs"
        case .candle1:  return "Candle #1"
        case .candle2:  return "Candle #2"
        case .lockdown: return "Lockdown"
        case .hatch:    return "Hatch day"
        }
    }
    var icon: String {
        switch self {
        case .start:    return "flame.fill"
        case .candle1:  return "flashlight.on.fill"
        case .candle2:  return "flashlight.on.fill"
        case .lockdown: return "lock.fill"
        case .hatch:    return "checkmark.seal.fill"
        }
    }
}

struct Milestone: Identifiable {
    var id: String { kind.rawValue }
    var kind: MilestoneKind
    var day: Int
}

// MARK: - Clutch

struct Clutch: Identifiable, Codable, Hashable {
    var id = UUID()
    var title: String
    var henID: String = ""
    var species: Species = .chicken
    var eggsCount: Int = 6
    var startDate: Date = Date()
    var nestLabel: String = ""
    var separateNest: Bool = true
    var flockNearby: Bool = true
    var status: ClutchStatus = .sitting
    var priority: Priority = .normal
    var notes: String = ""
    var imageName: String? = nil

    var eggs: [Egg] = []
    var broodyChecks: [BroodyCheck] = []
    var careLogs: [CareLog] = []
    var candlingLogs: [CandlingLog] = []
    var markups: [NestMarkup] = []
    var fosterAdds: [FosterAdd] = []
    var safetyLogs: [SafetyLog] = []
    var healthLogs: [HealthLog] = []
    var lockdown = Lockdown()
    var hatch: HatchResult? = nil
    var integration: Integration? = nil
    var approval: Approval? = nil

    // MARK: Computed

    var totalDays: Int { species.incubationDays }

    /// Day 0 == set date. Capped to total + a few days grace.
    var currentDay: Int {
        let cal = Calendar.current
        let start = cal.startOfDay(for: startDate)
        let today = cal.startOfDay(for: Date())
        let days = cal.dateComponents([.day], from: start, to: today).day ?? 0
        return max(0, min(days, totalDays + 5))
    }

    var hatchDate: Date {
        Calendar.current.date(byAdding: .day, value: totalDays, to: Calendar.current.startOfDay(for: startDate)) ?? startDate
    }

    var daysRemaining: Int { max(0, totalDays - currentDay) }

    var progress: Double {
        guard totalDays > 0 else { return 0 }
        return min(1.0, Double(currentDay) / Double(totalDays))
    }

    var milestones: [Milestone] {
        let lockDay = totalDays == 28 ? 25 : 18
        return [
            Milestone(kind: .start, day: 0),
            Milestone(kind: .candle1, day: 7),
            Milestone(kind: .candle2, day: 14),
            Milestone(kind: .lockdown, day: lockDay),
            Milestone(kind: .hatch, day: totalDays)
        ]
    }

    var liveEggs: Int { eggs.filter { $0.status == .live || $0.status == .unknown }.count }
    var clearEggs: Int { eggs.filter { $0.status == .clear || $0.status == .dead }.count }

    /// % of broody-care days logged in the last 7 days (reliability of daily off-nest break).
    var careReliability: Double {
        let cal = Calendar.current
        let recent = careLogs.filter {
            (cal.dateComponents([.day], from: $0.date, to: Date()).day ?? 99) <= 7
        }
        guard !recent.isEmpty else { return 0 }
        let good = recent.filter { $0.offNestBreak && $0.foodWater }.count
        return Double(good) / Double(recent.count)
    }

    var hatchRate: Double {
        guard let h = hatch else { return 0 }
        let setEggs = max(eggsCount, h.chicksHatched + h.unhatched)
        guard setEggs > 0 else { return 0 }
        return Double(h.chicksHatched) / Double(setEggs)
    }

    var isActive: Bool {
        ![.completed, .abandoned].contains(status)
    }

    /// Confidence she is a true broody (0...1) from latest check.
    var broodyConfidence: Double {
        guard let c = broodyChecks.last else { return 0.3 }
        var score = 0.0
        if c.staysOnNest { score += 0.4 }
        if c.puffsGrowls { score += 0.25 }
        if c.offNestMinutes <= 30 { score += 0.15 }
        score += Double(c.commitment) / 5.0 * 0.2
        return min(1.0, score)
    }
}

// MARK: - Reminders

enum ReminderType: String, Codable, CaseIterable, Identifiable {
    case offNest, candling, lockdown, hatch, general
    var id: String { rawValue }
    var label: String {
        switch self {
        case .offNest:  return "Daily off-nest break"
        case .candling: return "Candling day"
        case .lockdown: return "Lockdown day"
        case .hatch:    return "Expected hatch"
        case .general:  return "General"
        }
    }
    var icon: String {
        switch self {
        case .offNest:  return "drop.fill"
        case .candling: return "flashlight.on.fill"
        case .lockdown: return "lock.fill"
        case .hatch:    return "checkmark.seal.fill"
        case .general:  return "bell.fill"
        }
    }
    var color: Color {
        switch self {
        case .offNest:  return BF.action
        case .candling: return BF.primary
        case .lockdown: return BF.statusAttn
        case .hatch:    return BF.live
        case .general:  return BF.textSecondary
        }
    }
}

struct ReminderItem: Identifiable, Codable, Hashable {
    var id = UUID()
    var type: ReminderType
    var clutchID: UUID?
    var clutchTitle: String = ""
    var fireDate: Date
    var repeats: Bool = false
    var enabled: Bool = true
}

// MARK: - History feed

struct HistoryEvent: Identifiable, Codable, Hashable {
    var id = UUID()
    var date = Date()
    var clutchTitle: String
    var text: String
    var icon: String
}
