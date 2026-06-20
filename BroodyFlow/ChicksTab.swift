//
//  ChicksTab.swift
//  BroodyFlow
//
//  Tab 4 — Chicks hub + Chick & Hen Integration (11), Multiple Broodies (12),
//  Predator & Safety (13), Health Watch (14).
//

import SwiftUI

// MARK: - Chicks hub

struct ChicksTab: View {
    @EnvironmentObject var store: Store

    private var raising: [Clutch] {
        store.clutches.filter { $0.status == .hatched || $0.status == .brooding || $0.hatch != nil }
    }
    private var survival: Double {
        let withHatch = store.clutches.filter { $0.hatch != nil }
        guard !withHatch.isEmpty else { return 0 }
        return withHatch.map { $0.hatchRate }.reduce(0, +) / Double(withHatch.count)
    }

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    ScreenHeader(title: "Chicks",
                                 subtitle: "Help the hen raise her chicks safely.",
                                 icon: "leaf.fill")

                    HStack(spacing: 10) {
                        StatPill(value: "\(store.totalChicks)", label: "Chicks", icon: "leaf.fill", color: BF.live)
                        StatPill(value: pct(survival), label: "Survival", icon: "heart.fill", color: BF.action)
                        StatPill(value: "\(raising.count)", label: "Brooding", icon: "flame.fill", color: BF.primary)
                    }

                    NavigationLink(destination: MultipleBroodiesView()) {
                        HubNavRow(icon: "square.grid.2x2.fill", title: "Multiple Broodies",
                                  subtitle: "Manage several hens without mix-ups", tint: BF.action)
                    }

                    SectionHeader(title: "Raising chicks", icon: "leaf.fill")

                    if raising.isEmpty {
                        EmptyStateCard(icon: "leaf",
                                       title: "No chicks yet",
                                       message: "Once a clutch hatches, set up a safe brooding area here.")
                    } else {
                        ForEach(raising) { c in
                            BFCard {
                                VStack(alignment: .leading, spacing: 12) {
                                    HStack {
                                        Text(c.title).font(.bfHeadline(15)).foregroundColor(BF.textPrimary).lineLimit(1)
                                        Spacer()
                                        if let h = c.hatch {
                                            Text("\(h.chicksHatched) chicks").font(.bfCaption(12)).foregroundColor(BF.live)
                                        }
                                    }
                                    HStack(spacing: 8) {
                                        quick("leaf.fill", "Integration", BF.live, IntegrationView(clutchID: c.id))
                                        quick("shield.fill", "Safety", BF.danger, PredatorSafetyView(clutchID: c.id))
                                        quick("cross.case.fill", "Health", BF.action, HealthWatchView(clutchID: c.id))
                                    }
                                }
                            }
                        }
                    }

                    // Also allow safety/health for active sits
                    if !store.activeClutches.isEmpty {
                        SectionHeader(title: "Sitting hens — safety & health", icon: "shield.fill")
                        ForEach(store.activeClutches) { c in
                            BFCard {
                                VStack(alignment: .leading, spacing: 10) {
                                    Text(c.title).font(.bfHeadline(15)).foregroundColor(BF.textPrimary).lineLimit(1)
                                    HStack(spacing: 8) {
                                        quick("shield.fill", "Predator & Safety", BF.danger, PredatorSafetyView(clutchID: c.id))
                                        quick("cross.case.fill", "Health Watch", BF.action, HealthWatchView(clutchID: c.id))
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(20)
                .bfTabPadding()
            }
            .bfScreenBackground()
            .navigationBarTitle("Chicks", displayMode: .inline)
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func quick<D: View>(_ icon: String, _ title: String, _ tint: Color, _ dest: D) -> some View {
        NavigationLink(destination: dest) {
            VStack(spacing: 6) {
                Image(systemName: icon).foregroundColor(tint).font(.system(size: 17))
                Text(title).font(.bfCaption(10)).foregroundColor(BF.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(RoundedRectangle(cornerRadius: 12).fill(BF.bgSoft))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(BF.border, lineWidth: 1))
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - 11 Chick & Hen Integration

struct IntegrationView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var settings: AppSettings
    var clutchID: UUID
    @State private var chicks = 0
    @State private var protectedArea = true
    @State private var chickFeed = true
    @State private var lowWaterer = true
    @State private var flockRisk = 2
    @State private var note = ""
    @State private var toast: String? = nil
    @State private var goMultiple = false
    @State private var loaded = false

    var body: some View {
        Group {
            if let c = store.clutch(clutchID) {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 24).fill(BF.live.opacity(0.10)).frame(height: 150)
                            VStack(spacing: 0) {
                                HenNestIllustration(settle: 0.5, size: 100)
                                HStack(spacing: -6) {
                                    ChickView(size: 34); ChickView(size: 34); ChickView(size: 34)
                                }
                                .offset(y: -10)
                            }
                        }

                        ScreenHeader(title: "Chick & Hen Integration",
                                     subtitle: "Help the hen raise her chicks safely.",
                                     icon: "leaf.fill")

                        BFCard {
                            VStack(spacing: 14) {
                                BFStepperField(title: "Chicks", value: $chicks, range: 0...30, icon: "leaf.fill")
                                BFToggleRow(title: "Protected area from flock", icon: "lock.shield.fill", isOn: $protectedArea, tint: BF.live)
                                BFToggleRow(title: "Chick starter feed", icon: "circle.grid.2x2.fill", isOn: $chickFeed, tint: BF.action)
                                BFToggleRow(title: "Low / shallow waterer", icon: "drop.fill", isOn: $lowWaterer, tint: BF.primary)
                                RatingRow(title: "Flock risk", value: $flockRisk, color: BF.danger)
                                if flockRisk >= 4 || !protectedArea {
                                    warn("High flock risk — keep the hen and chicks separated until chicks are sturdy. Other birds may peck them.")
                                }
                                if !lowWaterer {
                                    warn("Use a shallow waterer or add pebbles — chicks can drown in deep water.")
                                }
                                BFField(title: "Note", placeholder: "Brooder corner, heat lamp off…", text: $note, icon: "text.alignleft")
                            }
                        }

                        VStack(spacing: 10) {
                            BFButton(title: "Save Integration", icon: "checkmark.circle.fill", kind: .live) { save(c) }
                            HStack(spacing: 10) {
                                BFButton(title: "Keep Plan", icon: "tray.and.arrow.down.fill", kind: .ghost) { save(c) }
                                BFButton(title: "Clear", icon: "arrow.uturn.backward", kind: .ghost) {
                                    protectedArea = true; chickFeed = true; lowWaterer = true; flockRisk = 2; note = ""
                                }
                            }
                            NavigationLink(destination: MultipleBroodiesView(), isActive: $goMultiple) { EmptyView() }.hidden()
                            BFButton(title: "Open Multiple Broodies", icon: "square.grid.2x2.fill", kind: .action) { goMultiple = true }
                        }
                    }
                    .padding(20)
                    .bfTabPadding()
                }
                .bfScreenBackground()
                .navigationBarTitle("Integration", displayMode: .inline)
                .toast($toast)
                .onAppear {
                    if !loaded {
                        if let i = c.integration {
                            chicks = i.chicks; protectedArea = i.protectedArea; chickFeed = i.chickFeed
                            lowWaterer = i.lowWaterer; flockRisk = i.flockRisk; note = i.note
                        } else if let h = c.hatch {
                            chicks = h.chicksHatched
                        }
                        loaded = true
                    }
                }
            } else {
                ClutchMissing()
            }
        }
    }

    private func save(_ c: Clutch) {
        settings.notify(.success)
        store.update(clutchID) { cl in
            cl.integration = Integration(chicks: chicks, protectedArea: protectedArea,
                                         chickFeed: chickFeed, lowWaterer: lowWaterer,
                                         flockRisk: flockRisk, note: note)
            if cl.status == .hatched { cl.status = .brooding }
        }
        store.log("Integration plan saved", clutch: c, icon: "leaf.fill")
        withAnimation { toast = "Integration saved" }
    }

    private func warn(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundColor(BF.danger)
            Text(text).font(.bfCaption(12)).foregroundColor(BF.textPrimary)
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 10).fill(BF.danger.opacity(0.10)))
    }
}

// MARK: - 12 Multiple Broodies

struct MultipleBroodiesView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var settings: AppSettings
    @State private var toast: String? = nil
    @State private var goSafety = false

    private var stealingRisk: Bool {
        let nearbyShared = store.activeClutches.filter { !$0.separateNest && $0.flockNearby }
        return nearbyShared.count >= 2
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                // Scene
                ZStack {
                    RoundedRectangle(cornerRadius: 24).fill(BF.bgSoft).frame(height: 130)
                    HStack(spacing: 16) {
                        HenNestIllustration(settle: 1, size: 80)
                        HenNestIllustration(settle: 1, size: 80)
                        HenNestIllustration(settle: 1, size: 80)
                    }
                }

                ScreenHeader(title: "Multiple Broodies",
                             subtitle: "Manage several broodies without mix-ups.",
                             icon: "square.grid.2x2.fill")

                if stealingRisk {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill").foregroundColor(BF.danger)
                        Text("Egg-stealing risk: two or more hens share space with no separate nests. Hens may roll eggs between nests or fight. Separate them.")
                            .font(.bfCaption(12)).foregroundColor(BF.textPrimary)
                    }
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 12).fill(BF.danger.opacity(0.10)))
                }

                if store.activeClutches.isEmpty {
                    EmptyStateCard(icon: "square.grid.2x2",
                                   title: "No active broodies",
                                   message: "Active sitting hens appear here so you can keep their nests separated.")
                } else {
                    ForEach(store.activeClutches) { c in
                        if let b = store.binding(c.id) {
                            BFCard {
                                VStack(alignment: .leading, spacing: 12) {
                                    HStack {
                                        HenNestIllustration(settle: 1, showEggs: false, size: 40)
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(c.title).font(.bfHeadline(15)).foregroundColor(BF.textPrimary).lineLimit(1)
                                            Text(c.nestLabel.isEmpty ? "No nest label" : c.nestLabel)
                                                .font(.bfCaption(11)).foregroundColor(BF.textSecondary)
                                        }
                                        Spacer()
                                        Image(systemName: c.separateNest ? "checkmark.shield.fill" : "exclamationmark.shield.fill")
                                            .foregroundColor(c.separateNest ? BF.live : BF.statusAttn)
                                    }
                                    BFToggleRow(title: "Separate nest", icon: "lock.shield.fill", isOn: b.separateNest, tint: BF.live)
                                    BFToggleRow(title: "Flock nearby", icon: "square.grid.2x2.fill", isOn: b.flockNearby, tint: BF.action)
                                    BFField(title: "Nest label", placeholder: "Corner box A", text: b.nestLabel, icon: "mappin.circle.fill")
                                }
                            }
                        }
                    }
                }

                VStack(spacing: 10) {
                    BFButton(title: "Save Group", icon: "checkmark.circle.fill", kind: .primary) {
                        settings.notify(.success)
                        store.logText("Broody group saved", title: "Multiple Broodies", icon: "square.grid.2x2.fill")
                        withAnimation { toast = "Group saved" }
                    }
                    HStack(spacing: 10) {
                        BFButton(title: "Keep Group", icon: "tray.and.arrow.down.fill", kind: .ghost) {
                            withAnimation { toast = "Kept" }
                        }
                        BFButton(title: "Separate All", icon: "lock.shield.fill", kind: .ghost) {
                            for c in store.activeClutches {
                                store.update(c.id) { $0.separateNest = true }
                            }
                            withAnimation { toast = "All separated" }
                        }
                    }
                    if let first = store.activeClutches.first {
                        NavigationLink(destination: PredatorSafetyView(clutchID: first.id), isActive: $goSafety) { EmptyView() }.hidden()
                        BFButton(title: "Open Predator & Safety", icon: "shield.fill", kind: .action) { goSafety = true }
                    }
                }
            }
            .padding(20)
            .bfTabPadding()
        }
        .bfScreenBackground()
        .navigationBarTitle("Multiple Broodies", displayMode: .inline)
        .toast($toast)
    }
}

// MARK: - 13 Predator & Safety

struct PredatorSafetyView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var settings: AppSettings
    var clutchID: UUID
    @State private var nestSecure = true
    @State private var nightLock = true
    @State private var riskSource = ""
    @State private var action = ""
    @State private var toast: String? = nil
    @State private var goHealth = false

    private var safetyScore: Double {
        var s = 0.0
        if nestSecure { s += 0.5 }
        if nightLock { s += 0.5 }
        return s
    }

    var body: some View {
        Group {
            if let c = store.clutch(clutchID) {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 24)
                                .fill(LinearGradient(colors: [Color(hex: "#2A2110"), BF.bgDeep], startPoint: .top, endPoint: .bottom))
                                .frame(height: 140)
                            Image(systemName: "shield.fill").foregroundColor(BF.live).font(.system(size: 30)).offset(x: -70)
                            HenNestIllustration(settle: 1, size: 100)
                            Image(systemName: nightLock ? "lock.fill" : "lock.open.fill")
                                .foregroundColor(nightLock ? BF.live : BF.danger).font(.system(size: 24)).offset(x: 70)
                        }

                        ScreenHeader(title: "Predator & Safety",
                                     subtitle: "Keep the sitting hen safe — she's an easy target at night.",
                                     icon: "shield.fill")

                        BFCard {
                            VStack(spacing: 14) {
                                ConfidenceMeter(value: safetyScore, label: "Nest safety", color: safetyScore > 0.5 ? BF.live : BF.danger)
                                Divider().background(BF.divider)
                                BFToggleRow(title: "Nest secure (mesh/closed)", icon: "checkmark.shield.fill", isOn: $nestSecure, tint: BF.live)
                                BFToggleRow(title: "Locked at night", icon: "lock.fill", isOn: $nightLock, tint: BF.live)
                                BFField(title: "Risk source", placeholder: "Fox, rat, hawk, dog…", text: $riskSource, icon: "exclamationmark.triangle.fill")
                                BFField(title: "Action taken", placeholder: "Added hardware cloth…", text: $action, icon: "wrench.and.screwdriver.fill")
                            }
                        }

                        VStack(spacing: 10) {
                            BFButton(title: "Save Safety", icon: "checkmark.circle.fill", kind: .primary) { save(c) }
                            HStack(spacing: 10) {
                                BFButton(title: "Keep Safety", icon: "tray.and.arrow.down.fill", kind: .ghost) { save(c) }
                                BFButton(title: "Clear", icon: "arrow.uturn.backward", kind: .ghost) {
                                    nestSecure = true; nightLock = true; riskSource = ""; action = ""
                                }
                            }
                            NavigationLink(destination: HealthWatchView(clutchID: clutchID), isActive: $goHealth) { EmptyView() }.hidden()
                            BFButton(title: "Open Health Watch", icon: "cross.case.fill", kind: .action) { goHealth = true }
                        }

                        if !c.safetyLogs.isEmpty {
                            BFCard {
                                VStack(alignment: .leading, spacing: 10) {
                                    SectionHeader(title: "Safety history", icon: "clock.fill")
                                    ForEach(c.safetyLogs.reversed()) { s in
                                        HStack(spacing: 8) {
                                            Image(systemName: s.nestSecure && s.nightLock ? "checkmark.shield.fill" : "exclamationmark.shield.fill")
                                                .foregroundColor(s.nestSecure && s.nightLock ? BF.live : BF.statusAttn)
                                            Text(s.riskSource.isEmpty ? "Checked" : s.riskSource)
                                                .font(.bfCaption(12)).foregroundColor(BF.textPrimary)
                                            Spacer()
                                            Text(s.date.bfShort).font(.bfCaption(11)).foregroundColor(BF.textMuted)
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
                .navigationBarTitle("Safety", displayMode: .inline)
                .toast($toast)
            } else {
                ClutchMissing()
            }
        }
    }

    private func save(_ c: Clutch) {
        settings.notify(.success)
        let log = SafetyLog(nestSecure: nestSecure, nightLock: nightLock, riskSource: riskSource, action: action)
        store.update(clutchID) { $0.safetyLogs.append(log) }
        store.log("Safety checked", clutch: c, icon: "shield.fill")
        withAnimation { toast = "Safety saved" }
        riskSource = ""; action = ""
    }
}

// MARK: - 14 Health Watch

struct HealthWatchView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var settings: AppSettings
    var clutchID: UUID
    @State private var weightTrend = "Stable"
    @State private var nestMites = false
    @State private var stillBroody = false
    @State private var action = ""
    @State private var toast: String? = nil
    @State private var goDetail = false

    var body: some View {
        Group {
            if let c = store.clutch(clutchID) {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 24).fill(BF.bgSoft).frame(height: 130)
                            HStack(spacing: 18) {
                                Image(systemName: "scalemass.fill").foregroundColor(BF.primary).font(.system(size: 24))
                                HenNestIllustration(settle: 0.5, size: 90)
                                Image(systemName: "ant.fill").foregroundColor(nestMites ? BF.danger : BF.textMuted).font(.system(size: 22))
                            }
                        }

                        ScreenHeader(title: "Health Watch",
                                     subtitle: "Watch the hen's weight, mites and recovery.",
                                     icon: "cross.case.fill")

                        BFCard {
                            VStack(spacing: 14) {
                                ChipPicker(title: "Weight trend", options: ["Up", "Stable", "Down"],
                                           label: { $0 }, selection: $weightTrend)
                                if weightTrend == "Down" {
                                    warn("Weight dropping — a long sit drains a hen. Make sure she leaves daily to eat and drink.")
                                }
                                BFToggleRow(title: "Nest mites present", icon: "ant.fill", isOn: $nestMites, tint: BF.danger)
                                if nestMites {
                                    warn("Treat the nest and hen for mites — heavy mites can kill a sitting hen and chicks.")
                                }
                                BFToggleRow(title: "Still broody after hatch", icon: "flame.fill", isOn: $stillBroody, tint: BF.statusAttn)
                                if stillBroody {
                                    warn("If she stays broody too long with no eggs, gently break the broodiness so she recovers.")
                                }
                                BFField(title: "Action", placeholder: "Dusted nest, weighed hen…", text: $action, icon: "wrench.and.screwdriver.fill")
                            }
                        }

                        VStack(spacing: 10) {
                            BFButton(title: "Save Watch", icon: "checkmark.circle.fill", kind: .primary) { save(c) }
                            HStack(spacing: 10) {
                                BFButton(title: "Keep Watch", icon: "tray.and.arrow.down.fill", kind: .ghost) { save(c) }
                                BFButton(title: "Clear", icon: "arrow.uturn.backward", kind: .ghost) {
                                    weightTrend = "Stable"; nestMites = false; stillBroody = false; action = ""
                                }
                            }
                            NavigationLink(destination: ClutchDetailView(clutchID: clutchID), isActive: $goDetail) { EmptyView() }.hidden()
                            BFButton(title: "Open Clutch Detail", icon: "doc.text.fill", kind: .action) { goDetail = true }
                        }

                        if !c.healthLogs.isEmpty {
                            BFCard {
                                VStack(alignment: .leading, spacing: 10) {
                                    SectionHeader(title: "Health history", icon: "clock.fill")
                                    ForEach(c.healthLogs.reversed()) { h in
                                        HStack(spacing: 8) {
                                            Image(systemName: h.nestMites ? "ant.fill" : "checkmark.circle.fill")
                                                .foregroundColor(h.nestMites ? BF.danger : BF.live)
                                            Text("Weight \(h.weightTrend)\(h.nestMites ? " · mites" : "")")
                                                .font(.bfCaption(12)).foregroundColor(BF.textPrimary)
                                            Spacer()
                                            Text(h.date.bfShort).font(.bfCaption(11)).foregroundColor(BF.textMuted)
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
                .navigationBarTitle("Health", displayMode: .inline)
                .toast($toast)
            } else {
                ClutchMissing()
            }
        }
    }

    private func save(_ c: Clutch) {
        settings.notify(.success)
        let log = HealthLog(weightTrend: weightTrend, nestMites: nestMites, stillBroody: stillBroody, action: action)
        store.update(clutchID) { $0.healthLogs.append(log) }
        store.log("Health checked: \(weightTrend)", clutch: c, icon: "cross.case.fill")
        withAnimation { toast = "Health saved" }
        action = ""
    }

    private func warn(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundColor(BF.danger)
            Text(text).font(.bfCaption(12)).foregroundColor(BF.textPrimary)
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 10).fill(BF.danger.opacity(0.10)))
    }
}
