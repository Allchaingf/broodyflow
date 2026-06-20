//
//  DaysTab.swift
//  BroodyFlow
//
//  Tab 3 — Days hub + Day Arc Board (04), Broody Check (03),
//  Broody Care (07), Lockdown & Hatch Watch (09), Hatch Log (10).
//

import SwiftUI

// MARK: - Days hub

struct DaysTab: View {
    @EnvironmentObject var store: Store

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    ScreenHeader(title: "Days",
                                 subtitle: "Track the days, candling, lockdown and hatch.",
                                 icon: "calendar")

                    HStack(spacing: 10) {
                        StatPill(value: "\(store.activeClutches.count)", label: "Sitting", icon: "flame.fill", color: BF.primary)
                        StatPill(value: "\(store.careOnTrackToday)", label: "Cared today", icon: "drop.fill", color: BF.action)
                        StatPill(value: "\(dueSoon)", label: "Due ≤3d", icon: "checkmark.seal.fill", color: BF.live)
                    }

                    if store.activeClutches.isEmpty {
                        EmptyStateCard(icon: "calendar",
                                       title: "No active sits",
                                       message: "Active clutches show their day-by-day progress here.")
                    } else {
                        ForEach(store.activeClutches) { c in
                            NavigationLink(destination: DayArcBoardView(clutchID: c.id)) {
                                dayRow(c)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                }
                .padding(20)
                .bfTabPadding()
            }
            .bfScreenBackground()
            .navigationBarTitle("Days", displayMode: .inline)
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private var dueSoon: Int { store.activeClutches.filter { $0.daysRemaining <= 3 }.count }

    private func dayRow(_ c: Clutch) -> some View {
        BFCard {
            HStack(spacing: 14) {
                ZStack {
                    DayArcView(total: c.totalDays, current: c.currentDay,
                               milestones: [7, 14, c.totalDays == 28 ? 25 : 18])
                        .frame(width: 86, height: 86)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(c.title).font(.bfHeadline(15)).foregroundColor(BF.textPrimary).lineLimit(1)
                    Text(nextMilestone(c)).font(.bfCaption(12)).foregroundColor(BF.textSecondary)
                    StatusBadge(status: c.status)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundColor(BF.textMuted).font(.system(size: 13, weight: .bold))
            }
        }
    }

    private func nextMilestone(_ c: Clutch) -> String {
        if let next = c.milestones.first(where: { $0.day > c.currentDay }) {
            return "Next: \(next.kind.title) on day \(next.day)"
        }
        return "Hatch day reached"
    }
}

// MARK: - 04 Day Arc Board

struct DayArcBoardView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var settings: AppSettings
    var clutchID: UUID
    @State private var toast: String? = nil
    @State private var goLockdown = false
    @State private var goHatch = false

    var body: some View {
        Group {
            if let c = store.clutch(clutchID) {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        ScreenHeader(title: "Day Arc Board",
                                     subtitle: "Track the days and key milestones.",
                                     icon: "calendar")

                        BFCard {
                            VStack(spacing: 14) {
                                ZStack {
                                    DayArcView(total: c.totalDays, current: c.currentDay,
                                               milestones: c.milestones.map { $0.day })
                                        .frame(width: 220, height: 220)
                                    HenNestIllustration(settle: 1, size: 120)
                                }
                                Text("Set \(c.startDate.bfShort) · due \(c.hatchDate.bfShort)")
                                    .font(.bfCaption()).foregroundColor(BF.textSecondary)
                            }
                        }

                        BFCard {
                            VStack(alignment: .leading, spacing: 12) {
                                SectionHeader(title: "Milestones", icon: "flag.fill")
                                ForEach(c.milestones) { m in
                                    milestoneRow(m, current: c.currentDay)
                                }
                            }
                        }

                        VStack(spacing: 10) {
                            BFButton(title: "Advance Day", icon: "arrow.right.circle.fill", kind: .primary) {
                                advance(c)
                            }
                            BFButton(title: "Keep Board", icon: "tray.and.arrow.down.fill", kind: .ghost) {
                                withAnimation { toast = "Board kept" }
                            }
                            HStack(spacing: 10) {
                                NavigationLink(destination: LockdownView(clutchID: clutchID), isActive: $goLockdown) { EmptyView() }.hidden()
                                BFButton(title: "Lockdown", icon: "lock.fill", kind: .action) { goLockdown = true }
                                NavigationLink(destination: HatchLogView(clutchID: clutchID), isActive: $goHatch) { EmptyView() }.hidden()
                                BFButton(title: "Hatch Log", icon: "checkmark.seal.fill", kind: .live) { goHatch = true }
                            }
                        }
                    }
                    .padding(20)
                    .bfTabPadding()
                }
                .bfScreenBackground()
                .navigationBarTitle("Day Arc", displayMode: .inline)
                .toast($toast)
            } else {
                ClutchMissing()
            }
        }
    }

    private func milestoneRow(_ m: Milestone, current: Int) -> some View {
        let done = current >= m.day
        let isNext = !done && m.day == (store.clutch(clutchID)?.milestones.first(where: { $0.day > current })?.day ?? -1)
        return HStack(spacing: 12) {
            ZStack {
                Circle().fill(done ? BF.live.opacity(0.18) : (isNext ? BF.primary.opacity(0.18) : BF.bgSoft))
                    .frame(width: 38, height: 38)
                Image(systemName: done ? "checkmark" : m.kind.icon)
                    .foregroundColor(done ? BF.live : (isNext ? BF.primary : BF.textMuted))
                    .font(.system(size: 14, weight: .bold))
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(m.kind.title).font(.bfBody(14)).foregroundColor(BF.textPrimary)
                Text("Day \(m.day)").font(.bfCaption(11)).foregroundColor(BF.textSecondary)
            }
            Spacer()
            if done { Text("Done").font(.bfCaption(12)).foregroundColor(BF.live) }
            else if isNext { Text("Next").font(.bfCaption(12)).foregroundColor(BF.primary) }
        }
    }

    private func advance(_ c: Clutch) {
        guard c.currentDay < c.totalDays + 3 else {
            withAnimation { toast = "Already at hatch" }
            return
        }
        settings.haptic()
        // Shift the start date one day earlier so the derived day count advances.
        store.update(clutchID) { cl in
            cl.startDate = Calendar.current.date(byAdding: .day, value: -1, to: cl.startDate) ?? cl.startDate
            let lockDay = cl.totalDays == 28 ? 25 : 18
            if cl.currentDay >= lockDay && cl.status == .sitting { cl.status = .lockdown }
        }
        if let updated = store.clutch(clutchID) {
            store.log("Advanced to day \(updated.currentDay)", clutch: updated, icon: "arrow.right.circle.fill")
            withAnimation { toast = "Now day \(updated.currentDay)" }
        }
    }
}

// MARK: - 03 Broody Check

struct BroodyCheckView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var settings: AppSettings
    var clutchID: UUID
    @State private var staysOnNest = true
    @State private var puffsGrowls = true
    @State private var offNestMinutes = 15
    @State private var commitment = 3
    @State private var toast: String? = nil
    @State private var goEggs = false

    private var confidence: Double {
        var score = 0.0
        if staysOnNest { score += 0.4 }
        if puffsGrowls { score += 0.25 }
        if offNestMinutes <= 30 { score += 0.15 }
        score += Double(commitment) / 5.0 * 0.2
        return min(1, score)
    }

    var body: some View {
        Group {
            if let c = store.clutch(clutchID) {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 24).fill(BF.bgSoft).frame(height: 150)
                            HenNestIllustration(settle: CGFloat(confidence), size: 120)
                        }

                        ScreenHeader(title: "Broody Check",
                                     subtitle: "Confirm she's sitting tight.",
                                     icon: "flame.fill")

                        BFCard {
                            VStack(spacing: 14) {
                                ConfidenceMeter(value: confidence, label: "True broody confidence",
                                                color: confidence > 0.6 ? BF.live : BF.statusAttn)
                                if confidence < 0.5 {
                                    warnBanner("She may not be fully committed. Watch for her leaving the nest — a false broody risks the clutch.")
                                }
                                Divider().background(BF.divider)
                                BFToggleRow(title: "Stays on the nest", icon: "house.fill", isOn: $staysOnNest)
                                BFToggleRow(title: "Puffs up / growls", icon: "flame.fill", isOn: $puffsGrowls)
                                BFStepperField(title: "Off-nest time (min)", value: $offNestMinutes,
                                               range: 0...120, icon: "clock.fill")
                                RatingRow(title: "Commitment", value: $commitment, color: BF.primary)
                            }
                        }

                        VStack(spacing: 10) {
                            BFButton(title: "Save Check", icon: "checkmark.circle.fill", kind: .primary) {
                                save(c)
                            }
                            HStack(spacing: 10) {
                                BFButton(title: "Keep Check", icon: "tray.and.arrow.down.fill", kind: .ghost) { save(c) }
                                BFButton(title: "Clear", icon: "arrow.uturn.backward", kind: .ghost) {
                                    staysOnNest = true; puffsGrowls = true; offNestMinutes = 15; commitment = 3
                                }
                            }
                            NavigationLink(destination: EggsUnderHenView(clutchID: clutchID), isActive: $goEggs) { EmptyView() }.hidden()
                            BFButton(title: "Open Eggs Under Hen", icon: "circle.grid.2x2.fill", kind: .action) { goEggs = true }
                        }

                        if !c.broodyChecks.isEmpty {
                            BFCard {
                                VStack(alignment: .leading, spacing: 10) {
                                    SectionHeader(title: "Check history", icon: "clock.fill")
                                    ForEach(c.broodyChecks.reversed()) { ch in
                                        HStack {
                                            Image(systemName: ch.staysOnNest ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                                .foregroundColor(ch.staysOnNest ? BF.live : BF.statusAttn)
                                            Text("Commitment \(ch.commitment)/5 · off \(ch.offNestMinutes)m")
                                                .font(.bfCaption(13)).foregroundColor(BF.textPrimary)
                                            Spacer()
                                            Text(ch.date.bfShort).font(.bfCaption(11)).foregroundColor(BF.textMuted)
                                        }
                                        .padding(.vertical, 3)
                                    }
                                }
                            }
                        }
                    }
                    .padding(20)
                    .bfTabPadding()
                }
                .bfScreenBackground()
                .navigationBarTitle("Broody Check", displayMode: .inline)
                .toast($toast)
            } else {
                ClutchMissing()
            }
        }
    }

    private func save(_ c: Clutch) {
        settings.notify(.success)
        let check = BroodyCheck(staysOnNest: staysOnNest, puffsGrowls: puffsGrowls,
                                offNestMinutes: offNestMinutes, commitment: commitment)
        store.update(clutchID) { cl in
            cl.broodyChecks.append(check)
            if !staysOnNest && commitment <= 2 { cl.status = .abandoned }
        }
        store.log("Broody check: \(Int(confidence * 100))% confident", clutch: c, icon: "flame.fill")
        withAnimation { toast = "Check saved" }
    }

    private func warnBanner(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundColor(BF.danger)
            Text(text).font(.bfCaption(12)).foregroundColor(BF.textPrimary)
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 10).fill(BF.danger.opacity(0.10)))
    }
}

// MARK: - 07 Broody Care

struct BroodyCareView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var settings: AppSettings
    var clutchID: UUID
    @State private var offNestBreak = true
    @State private var foodWater = true
    @State private var dustBath = false
    @State private var droppings = true
    @State private var note = ""
    @State private var toast: String? = nil
    @State private var goFoster = false

    var body: some View {
        Group {
            if let c = store.clutch(clutchID) {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 24)
                                .fill(LinearGradient(colors: [BF.bgSoft, BF.actionGlow.opacity(0.3)],
                                                     startPoint: .top, endPoint: .bottom))
                                .frame(height: 130)
                            HStack(spacing: 20) {
                                Image(systemName: "drop.fill").foregroundColor(BF.action).font(.system(size: 26))
                                HenNestIllustration(settle: 0.4, size: 90)
                                Image(systemName: "leaf.fill").foregroundColor(BF.live).font(.system(size: 26))
                            }
                        }

                        ScreenHeader(title: "Broody Care",
                                     subtitle: "Make sure she eats, drinks and dusts daily.",
                                     icon: "drop.fill")

                        BFCard {
                            VStack(spacing: 12) {
                                ConfidenceMeter(value: c.careReliability, label: "7-day care reliability", color: BF.action)
                                Divider().background(BF.divider)
                                BFToggleRow(title: "Came off the nest today", icon: "figure.walk", isOn: $offNestBreak, tint: BF.action)
                                BFToggleRow(title: "Ate & drank", icon: "drop.fill", isOn: $foodWater, tint: BF.action)
                                BFToggleRow(title: "Dust bath", icon: "sparkles", isOn: $dustBath, tint: BF.primary)
                                BFToggleRow(title: "Big broody dropping", icon: "checkmark.seal.fill", isOn: $droppings, tint: BF.live)
                                BFField(title: "Note", placeholder: "Off nest ~10 min", text: $note, icon: "text.alignleft")
                            }
                        }

                        VStack(spacing: 10) {
                            BFButton(title: "Log Care", icon: "checkmark.circle.fill", kind: .action) { save(c) }
                            HStack(spacing: 10) {
                                BFButton(title: "Keep Care", icon: "tray.and.arrow.down.fill", kind: .ghost) { save(c) }
                                BFButton(title: "Clear", icon: "arrow.uturn.backward", kind: .ghost) {
                                    offNestBreak = true; foodWater = true; dustBath = false; droppings = true; note = ""
                                }
                            }
                            NavigationLink(destination: FosterView(clutchID: clutchID), isActive: $goFoster) { EmptyView() }.hidden()
                            BFButton(title: "Open Foster & Add", icon: "arrow.down.circle.fill", kind: .primary) { goFoster = true }
                        }

                        if !c.careLogs.isEmpty {
                            BFCard {
                                VStack(alignment: .leading, spacing: 10) {
                                    SectionHeader(title: "Care log", icon: "clock.fill")
                                    ForEach(c.careLogs.reversed().prefix(8)) { l in
                                        HStack(spacing: 8) {
                                            Image(systemName: l.offNestBreak && l.foodWater ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                                                .foregroundColor(l.offNestBreak && l.foodWater ? BF.live : BF.statusAttn)
                                            Text(careSummary(l)).font(.bfCaption(12)).foregroundColor(BF.textPrimary)
                                            Spacer()
                                            Text(l.date.bfShort).font(.bfCaption(11)).foregroundColor(BF.textMuted)
                                        }
                                        .padding(.vertical, 2)
                                    }
                                }
                            }
                        }
                    }
                    .padding(20)
                    .bfTabPadding()
                }
                .bfScreenBackground()
                .navigationBarTitle("Broody Care", displayMode: .inline)
                .toast($toast)
            } else {
                ClutchMissing()
            }
        }
    }

    private func careSummary(_ l: CareLog) -> String {
        var parts: [String] = []
        if l.offNestBreak { parts.append("off-nest") }
        if l.foodWater { parts.append("ate") }
        if l.dustBath { parts.append("dust") }
        return parts.isEmpty ? "no break logged" : parts.joined(separator: " · ")
    }

    private func save(_ c: Clutch) {
        settings.notify(.success)
        let log = CareLog(offNestBreak: offNestBreak, foodWater: foodWater,
                          dustBath: dustBath, droppings: droppings, note: note)
        store.update(clutchID) { $0.careLogs.append(log) }
        store.log("Care logged", clutch: c, icon: "drop.fill")
        withAnimation { toast = "Care logged" }
        note = ""
    }
}

// MARK: - 09 Lockdown & Hatch Watch

struct LockdownView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var settings: AppSettings
    var clutchID: UUID
    @State private var toast: String? = nil
    @State private var goHatch = false

    var body: some View {
        Group {
            if let c = store.clutch(clutchID), let b = store.binding(clutchID) {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        // Do-not-disturb banner
                        if c.lockdown.started {
                            HStack(spacing: 12) {
                                Image(systemName: "lock.fill").foregroundColor(.white).font(.system(size: 22))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("DO NOT DISTURB").font(.bfHeadline(16)).foregroundColor(.white)
                                    Text("Lockdown from day \(c.lockdown.startDay) · watch for pips")
                                        .font(.bfCaption(12)).foregroundColor(.white.opacity(0.9))
                                }
                                Spacer()
                            }
                            .padding(16)
                            .background(RoundedRectangle(cornerRadius: 18).fill(BF.action))
                            .shadow(color: BF.action.opacity(0.4), radius: 8, y: 4)
                        }

                        ZStack {
                            RoundedRectangle(cornerRadius: 24).fill(BF.bgSoft).frame(height: 140)
                            HenNestIllustration(settle: 1, size: 110)
                            if c.lockdown.firstPip {
                                Image(systemName: "sparkles").foregroundColor(BF.primary)
                                    .font(.system(size: 22)).offset(x: 60, y: -30)
                            }
                        }

                        ScreenHeader(title: "Lockdown & Hatch Watch",
                                     subtitle: "From day 18: stop disturbing, watch for pips.",
                                     icon: "lock.fill")

                        BFCard {
                            VStack(spacing: 14) {
                                BFStepperField(title: "Lockdown day", value: b.lockdown.startDay,
                                               range: 14...c.totalDays, icon: "calendar")
                                BFToggleRow(title: "Do not disturb", icon: "lock.fill", isOn: b.lockdown.doNotDisturb, tint: BF.action)
                                BFToggleRow(title: "First pip seen", icon: "sparkles", isOn: b.lockdown.firstPip, tint: BF.primary)
                                BFField(title: "Humidity note", placeholder: "Misted nest, humid day…",
                                        text: b.lockdown.humidityNote, icon: "drop.fill")
                            }
                        }

                        VStack(spacing: 10) {
                            BFButton(title: c.lockdown.started ? "Lockdown Active" : "Start Lockdown",
                                     icon: "lock.fill", kind: c.lockdown.started ? .ghost : .action) {
                                start(c)
                            }
                            BFButton(title: "Keep Watch", icon: "eye.fill", kind: .ghost) {
                                withAnimation { toast = "Watching" }
                            }
                            HStack(spacing: 10) {
                                BFButton(title: "Clear", icon: "arrow.uturn.backward", kind: .ghost) {
                                    store.update(clutchID) {
                                        $0.lockdown = Lockdown(startDay: $0.totalDays == 28 ? 25 : 18)
                                        if $0.status == .lockdown { $0.status = .sitting }
                                    }
                                    withAnimation { toast = "Reset" }
                                }
                                NavigationLink(destination: HatchLogView(clutchID: clutchID), isActive: $goHatch) { EmptyView() }.hidden()
                                BFButton(title: "Hatch Log", icon: "checkmark.seal.fill", kind: .live) { goHatch = true }
                            }
                        }
                    }
                    .padding(20)
                    .bfTabPadding()
                }
                .bfScreenBackground()
                .navigationBarTitle("Lockdown", displayMode: .inline)
                .toast($toast)
                .onAppear {
                    if c.lockdown.startDay == 18 && c.totalDays == 28 {
                        store.update(clutchID) { $0.lockdown.startDay = 25 }
                    }
                }
            } else {
                ClutchMissing()
            }
        }
    }

    private func start(_ c: Clutch) {
        settings.notify(.success)
        store.update(clutchID) { cl in
            cl.lockdown.started = true
            cl.lockdown.startedDate = Date()
            cl.lockdown.doNotDisturb = true
            cl.status = .lockdown
        }
        store.log("Lockdown started", clutch: c, icon: "lock.fill")
        withAnimation { toast = "Lockdown started" }
    }
}

// MARK: - 10 Hatch Log

struct HatchLogView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var settings: AppSettings
    var clutchID: UUID
    @State private var chicksHatched = 0
    @State private var unhatched = 0
    @State private var assisted = false
    @State private var date = Date()
    @State private var toast: String? = nil
    @State private var goIntegration = false
    @State private var loaded = false

    var body: some View {
        Group {
            if let c = store.clutch(clutchID) {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 24).fill(BF.live.opacity(0.10)).frame(height: 150)
                            HStack(spacing: -10) {
                                ChickView(size: 50)
                                ChickView(size: 64)
                                ChickView(size: 50)
                            }
                        }

                        ScreenHeader(title: "Hatch Log",
                                     subtitle: "Log chicks hatched and any unhatched.",
                                     icon: "checkmark.seal.fill")

                        BFCard {
                            VStack(spacing: 14) {
                                BFStepperField(title: "Chicks hatched", value: $chicksHatched,
                                               range: 0...max(1, c.eggsCount + 10), icon: "leaf.fill")
                                BFStepperField(title: "Unhatched eggs", value: $unhatched,
                                               range: 0...max(1, c.eggsCount + 10), icon: "circle.fill")
                                BFToggleRow(title: "Assisted hatch", icon: "hand.raised.fill", isOn: $assisted, tint: BF.action)
                                BFDateField(title: "Hatch date", date: $date)

                                let total = max(chicksHatched + unhatched, 1)
                                ConfidenceMeter(value: Double(chicksHatched) / Double(total),
                                                label: "Hatch rate", color: BF.live)
                            }
                        }

                        VStack(spacing: 10) {
                            BFButton(title: "Log Hatch", icon: "checkmark.circle.fill", kind: .live) { save(c) }
                            HStack(spacing: 10) {
                                BFButton(title: "Keep Hatch", icon: "tray.and.arrow.down.fill", kind: .ghost) { save(c) }
                                BFButton(title: "Clear", icon: "arrow.uturn.backward", kind: .ghost) {
                                    chicksHatched = 0; unhatched = 0; assisted = false; date = Date()
                                }
                            }
                            NavigationLink(destination: IntegrationView(clutchID: clutchID), isActive: $goIntegration) { EmptyView() }.hidden()
                            BFButton(title: "Open Chick Integration", icon: "leaf.fill", kind: .primary) { goIntegration = true }
                        }
                    }
                    .padding(20)
                    .bfTabPadding()
                }
                .bfScreenBackground()
                .navigationBarTitle("Hatch Log", displayMode: .inline)
                .toast($toast)
                .onAppear {
                    if !loaded, let h = c.hatch {
                        chicksHatched = h.chicksHatched; unhatched = h.unhatched
                        assisted = h.assisted; date = h.date
                    }
                    loaded = true
                }
            } else {
                ClutchMissing()
            }
        }
    }

    private func save(_ c: Clutch) {
        settings.notify(.success)
        store.update(clutchID) { cl in
            cl.hatch = HatchResult(chicksHatched: chicksHatched, unhatched: unhatched, assisted: assisted, date: date)
            cl.status = chicksHatched > 0 ? .hatched : cl.status
            // Mark hatched eggs
            var marked = 0
            for i in cl.eggs.indices where marked < chicksHatched {
                if cl.eggs[i].status == .live || cl.eggs[i].status == .unknown {
                    cl.eggs[i].status = .hatched; marked += 1
                }
            }
        }
        store.log("Hatch logged: \(chicksHatched) chicks", clutch: c, icon: "checkmark.seal.fill")
        withAnimation { toast = "Hatch logged" }
    }
}
