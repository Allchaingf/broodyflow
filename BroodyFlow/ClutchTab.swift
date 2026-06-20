//
//  ClutchTab.swift
//  BroodyFlow
//
//  Tab 2 — Clutch hub + Nest Photo Markup (02), Eggs Under Hen (05),
//  Candle Under Hen (06), Foster & Add Eggs (08).
//

import SwiftUI

// MARK: - Clutch hub

struct ClutchTab: View {
    @EnvironmentObject var store: Store

    private var totalLive: Int { store.clutches.map { $0.liveEggs }.reduce(0, +) }
    private var totalClear: Int { store.clutches.map { $0.clearEggs }.reduce(0, +) }

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    ScreenHeader(title: "Clutch",
                                 subtitle: "Number the eggs, candle them and foster under the hen.",
                                 icon: "circle.grid.2x2.fill")

                    HStack(spacing: 10) {
                        StatPill(value: "\(totalLive)", label: "Live eggs", icon: "circle.fill", color: BF.live)
                        StatPill(value: "\(totalClear)", label: "Clears", icon: "xmark.circle.fill", color: BF.danger)
                        StatPill(value: "\(store.clutches.count)", label: "Clutches", icon: "circle.grid.2x2.fill", color: BF.primary)
                    }

                    if store.clutches.isEmpty {
                        EmptyStateCard(icon: "circle.grid.2x2",
                                       title: "No eggs to track yet",
                                       message: "Create a clutch in the Hens tab to start numbering and candling eggs.")
                    } else {
                        ForEach(store.clutches) { c in
                            clutchBlock(c)
                        }
                    }
                }
                .padding(20)
                .bfTabPadding()
            }
            .bfScreenBackground()
            .navigationBarTitle("Clutch", displayMode: .inline)
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func clutchBlock(_ c: Clutch) -> some View {
        BFCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(c.title).font(.bfHeadline(16)).foregroundColor(BF.textPrimary).lineLimit(1)
                    Spacer()
                    StatusBadge(status: c.status)
                }
                Text("\(c.liveEggs) live · \(c.clearEggs) clear · day \(c.currentDay)")
                    .font(.bfCaption(12)).foregroundColor(BF.textSecondary)

                HStack(spacing: 8) {
                    quick("circle.grid.2x2.fill", "Eggs", BF.live, EggsUnderHenView(clutchID: c.id))
                    quick("flashlight.on.fill", "Candle", BF.primary, CandleView(clutchID: c.id))
                    quick("camera.fill", "Markup", BF.action, NestMarkupView(clutchID: c.id))
                    quick("arrow.down.circle.fill", "Foster", BF.primary, FosterView(clutchID: c.id))
                }
            }
        }
    }

    private func quick<D: View>(_ icon: String, _ title: String, _ tint: Color, _ dest: D) -> some View {
        NavigationLink(destination: dest) {
            VStack(spacing: 6) {
                Image(systemName: icon).foregroundColor(tint).font(.system(size: 18))
                Text(title).font(.bfCaption(11)).foregroundColor(BF.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(RoundedRectangle(cornerRadius: 12).fill(BF.bgSoft))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(BF.border, lineWidth: 1))
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Missing clutch fallback

struct ClutchMissing: View {
    var body: some View {
        EmptyStateCard(icon: "exclamationmark.triangle",
                       title: "Clutch unavailable",
                       message: "This clutch was removed.")
            .padding()
            .bfScreenBackground()
    }
}

// MARK: - 05 Eggs Under Hen

struct EggsUnderHenView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var settings: AppSettings
    var clutchID: UUID
    @State private var selected: Int = 1
    @State private var toast: String? = nil
    @State private var goCandle = false

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 4)

    var body: some View {
        Group {
            if let c = store.clutch(clutchID), let b = store.binding(clutchID) {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        ScreenHeader(title: "Eggs Under Hen",
                                     subtitle: "Number the eggs and track each one.",
                                     icon: "circle.grid.2x2.fill")

                        // Grid
                        BFCard {
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    SectionHeader(title: "\(c.eggs.count) eggs", icon: "circle.grid.2x2.fill")
                                    Spacer()
                                    Text("\(c.liveEggs) live").font(.bfCaption()).foregroundColor(BF.live)
                                }
                                LazyVGrid(columns: columns, spacing: 14) {
                                    ForEach(c.eggs) { egg in
                                        Button {
                                            settings.haptic()
                                            selected = egg.number
                                        } label: {
                                            VStack(spacing: 4) {
                                                EggBadge(status: egg.status, number: egg.number, size: 46)
                                                    .scaleEffect(selected == egg.number ? 1.12 : 1)
                                                Text(egg.status.short)
                                                    .font(.system(size: 9, weight: .semibold, design: .rounded))
                                                    .foregroundColor(egg.status.color)
                                            }
                                            .padding(6)
                                            .background(
                                                RoundedRectangle(cornerRadius: 12)
                                                    .stroke(selected == egg.number ? BF.primary : Color.clear, lineWidth: 2)
                                            )
                                        }
                                        .buttonStyle(PlainButtonStyle())
                                    }
                                }
                            }
                        }

                        // Selected egg editor
                        if let idx = c.eggs.firstIndex(where: { $0.number == selected }) {
                            BFCard {
                                VStack(alignment: .leading, spacing: 14) {
                                    SectionHeader(title: "Egg #\(selected)", icon: "pencil")
                                    Text("Status").font(.bfCaption()).foregroundColor(BF.textSecondary)
                                    statusGrid(b.eggs[idx].status)
                                    BFField(title: "Marked", placeholder: "Pencil mark / position",
                                            text: b.eggs[idx].marked, icon: "pencil")
                                    BFField(title: "Note", placeholder: "Anything notable",
                                            text: b.eggs[idx].note, icon: "text.alignleft")
                                }
                            }
                        }

                        // Buttons
                        VStack(spacing: 10) {
                            BFButton(title: "Save Eggs", icon: "checkmark.circle.fill", kind: .live) {
                                settings.notify(.success)
                                store.log("Eggs updated (\(c.liveEggs) live)", clutch: c, icon: "circle.grid.2x2.fill")
                                withAnimation { toast = "Eggs saved" }
                            }
                            HStack(spacing: 10) {
                                BFButton(title: "Keep Eggs", icon: "tray.and.arrow.down.fill", kind: .ghost) {
                                    withAnimation { toast = "Kept" }
                                }
                                BFButton(title: "Clear", icon: "arrow.uturn.backward", kind: .ghost) {
                                    store.update(clutchID) { cl in
                                        for i in cl.eggs.indices {
                                            cl.eggs[i].status = .unknown
                                            cl.eggs[i].note = ""
                                            cl.eggs[i].marked = ""
                                        }
                                    }
                                    withAnimation { toast = "Reset" }
                                }
                            }
                            NavigationLink(destination: CandleView(clutchID: clutchID), isActive: $goCandle) { EmptyView() }.hidden()
                            BFButton(title: "Open Candle Under Hen", icon: "flashlight.on.fill", kind: .action) {
                                goCandle = true
                            }
                        }
                    }
                    .padding(20)
                    .bfTabPadding()
                }
                .bfScreenBackground()
                .navigationBarTitle("Eggs", displayMode: .inline)
                .toast($toast)
            } else {
                ClutchMissing()
            }
        }
    }

    private func statusGrid(_ binding: Binding<EggStatus>) -> some View {
        let opts: [EggStatus] = [.unknown, .live, .clear, .dead, .removed, .hatched]
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
            ForEach(opts) { s in
                let sel = binding.wrappedValue == s
                Button {
                    settings.haptic()
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { binding.wrappedValue = s }
                } label: {
                    Text(s.short)
                        .font(.bfCaption(12))
                        .foregroundColor(sel ? .white : BF.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(RoundedRectangle(cornerRadius: 10).fill(sel ? s.color : BF.bgSoft))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(BF.border, lineWidth: sel ? 0 : 1))
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
    }
}

// MARK: - 06 Candle Under Hen

struct CandleView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var settings: AppSettings
    var clutchID: UUID
    @State private var day = 7
    @State private var eggNo = 1
    @State private var result: EggStatus = .live
    @State private var remove = false
    @State private var toast: String? = nil
    @State private var goCare = false

    var body: some View {
        Group {
            if let c = store.clutch(clutchID) {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        // Illustration: egg against the light
                        ZStack {
                            RoundedRectangle(cornerRadius: 24).fill(BF.bgSoft).frame(height: 140)
                            ZStack {
                                Circle().fill(BF.primaryGlow.opacity(0.4)).frame(width: 90, height: 90).blur(radius: 8)
                                EggBadge(status: result, number: nil, size: 72)
                            }
                        }

                        ScreenHeader(title: "Candle Under Hen",
                                     subtitle: "Quick-candle on day 7 and 14. Remove clears so they don't rot.",
                                     icon: "flashlight.on.fill")

                        BFCard {
                            VStack(spacing: 14) {
                                ChipPicker(title: "Candling day",
                                           options: Array(Set([7, 14, max(1, c.currentDay)])).sorted(),
                                           label: { "Day \($0)" },
                                           selection: $day)
                                BFStepperField(title: "Egg number", value: $eggNo,
                                               range: 1...max(1, c.eggs.count), icon: "number")
                                Text("Result").font(.bfCaption()).foregroundColor(BF.textSecondary)
                                HStack(spacing: 8) {
                                    resultChip(.live, "Veins / movement")
                                    resultChip(.clear, "Clear")
                                    resultChip(.dead, "Quit")
                                }
                                BFToggleRow(title: "Remove from under hen", icon: "trash.fill",
                                            isOn: $remove, tint: BF.danger)
                            }
                        }

                        VStack(spacing: 10) {
                            BFButton(title: "Log Candling", icon: "checkmark.circle.fill", kind: .primary) {
                                logCandling(c)
                            }
                            HStack(spacing: 10) {
                                BFButton(title: "Keep Result", icon: "tray.and.arrow.down.fill", kind: .ghost) {
                                    withAnimation { toast = "Kept" }
                                }
                                BFButton(title: "Clear", icon: "arrow.uturn.backward", kind: .ghost) {
                                    day = 7; eggNo = 1; result = .live; remove = false
                                }
                            }
                            NavigationLink(destination: BroodyCareView(clutchID: clutchID), isActive: $goCare) { EmptyView() }.hidden()
                            BFButton(title: "Open Broody Care", icon: "drop.fill", kind: .action) {
                                goCare = true
                            }
                        }

                        // History
                        if !c.candlingLogs.isEmpty {
                            BFCard {
                                VStack(alignment: .leading, spacing: 10) {
                                    SectionHeader(title: "Candling history", icon: "clock.fill")
                                    ForEach(c.candlingLogs.reversed()) { log in
                                        HStack(spacing: 10) {
                                            EggBadge(status: log.result, number: log.eggNumber, size: 30)
                                            VStack(alignment: .leading, spacing: 1) {
                                                Text("Day \(log.day) · Egg #\(log.eggNumber)")
                                                    .font(.bfCaption(13)).foregroundColor(BF.textPrimary)
                                                Text(log.result.label + (log.remove ? " · removed" : ""))
                                                    .font(.bfCaption(11)).foregroundColor(log.result.color)
                                            }
                                            Spacer()
                                            Text(log.date.bfShort).font(.bfCaption(11)).foregroundColor(BF.textMuted)
                                        }
                                        .padding(.vertical, 4)
                                    }
                                }
                            }
                        }
                    }
                    .padding(20)
                    .bfTabPadding()
                }
                .bfScreenBackground()
                .navigationBarTitle("Candle", displayMode: .inline)
                .toast($toast)
            } else {
                ClutchMissing()
            }
        }
    }

    private func resultChip(_ s: EggStatus, _ label: String) -> some View {
        let sel = result == s
        return Button {
            settings.haptic()
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                result = s
                remove = (s == .clear || s == .dead)
            }
        } label: {
            VStack(spacing: 4) {
                Circle().fill(s.color).frame(width: 14, height: 14)
                Text(label).font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundColor(sel ? BF.textPrimary : BF.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 12).fill(sel ? s.color.opacity(0.12) : BF.bgSoft))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(sel ? s.color : BF.border, lineWidth: sel ? 2 : 1))
        }
        .buttonStyle(PlainButtonStyle())
    }

    private func logCandling(_ c: Clutch) {
        settings.notify(.success)
        store.update(clutchID) { cl in
            cl.candlingLogs.append(CandlingLog(day: day, eggNumber: eggNo, result: result, remove: remove))
            if let idx = cl.eggs.firstIndex(where: { $0.number == eggNo }) {
                cl.eggs[idx].status = remove ? .removed : result
            }
        }
        store.log("Candled egg #\(eggNo): \(result.short)", clutch: c, icon: "flashlight.on.fill")
        withAnimation { toast = remove ? "Logged · egg removed" : "Candling logged" }
    }
}

// MARK: - 02 Nest Photo Markup

struct NestMarkupView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var settings: AppSettings
    var clutchID: UUID
    @State private var imageName: String? = nil
    @State private var caption = ""
    @State private var areaNote = ""
    @State private var severity = 1
    @State private var toast: String? = nil
    @State private var goArc = false

    var body: some View {
        Group {
            if let c = store.clutch(clutchID) {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        ScreenHeader(title: "Nest Photo Markup",
                                     subtitle: "Photo the nest and mark anything off.",
                                     icon: "camera.fill")

                        BFCard {
                            VStack(spacing: 14) {
                                PhotoField(title: "Nest photo", imageName: $imageName)
                                BFField(title: "Caption", placeholder: "e.g. cracked egg back-left",
                                        text: $caption, icon: "text.bubble.fill")
                                BFField(title: "Mark area / issue", placeholder: "Soiled bedding, broken egg…",
                                        text: $areaNote, icon: "mappin.circle.fill")
                                RatingRow(title: "Severity", value: $severity, color: BF.danger)
                            }
                        }

                        VStack(spacing: 10) {
                            BFButton(title: "Pin Markup", icon: "mappin.and.ellipse", kind: .primary) {
                                pin(c)
                            }
                            HStack(spacing: 10) {
                                BFButton(title: "Keep Markup", icon: "tray.and.arrow.down.fill", kind: .ghost) {
                                    pin(c)
                                }
                                BFButton(title: "Clear", icon: "arrow.uturn.backward", kind: .ghost) {
                                    clear()
                                }
                            }
                            NavigationLink(destination: DayArcBoardView(clutchID: clutchID), isActive: $goArc) { EmptyView() }.hidden()
                            BFButton(title: "Open Day Arc", icon: "calendar", kind: .action) { goArc = true }
                        }

                        if !c.markups.isEmpty {
                            BFCard {
                                VStack(alignment: .leading, spacing: 12) {
                                    SectionHeader(title: "Markup history", icon: "clock.fill")
                                    ForEach(c.markups.reversed()) { m in
                                        HStack(spacing: 10) {
                                            StoredImageView(name: m.imageName, height: 56, cornerRadius: 10)
                                                .frame(width: 70)
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(m.caption.isEmpty ? "Markup" : m.caption)
                                                    .font(.bfCaption(13)).foregroundColor(BF.textPrimary)
                                                Text(m.areaNote).font(.bfCaption(11)).foregroundColor(BF.textSecondary)
                                                    .lineLimit(1)
                                            }
                                            Spacer()
                                            severityDot(m.severity)
                                        }
                                        .padding(.vertical, 4)
                                    }
                                }
                            }
                        }
                    }
                    .padding(20)
                    .bfTabPadding()
                }
                .bfScreenBackground()
                .navigationBarTitle("Markup", displayMode: .inline)
                .toast($toast)
            } else {
                ClutchMissing()
            }
        }
    }

    private func severityDot(_ s: Int) -> some View {
        HStack(spacing: 2) {
            ForEach(1...5, id: \.self) { i in
                Circle().fill(i <= s ? BF.danger : BF.border).frame(width: 6, height: 6)
            }
        }
    }

    private func pin(_ c: Clutch) {
        settings.notify(.success)
        let m = NestMarkup(caption: caption, severity: severity, areaNote: areaNote, imageName: imageName)
        store.update(clutchID) { $0.markups.append(m) }
        store.log("Nest markup pinned", clutch: c, icon: "mappin.and.ellipse")
        withAnimation { toast = "Markup pinned" }
        // Reset only the editable fields, keep the photo binding cleared for a new one.
        caption = ""; areaNote = ""; severity = 1; imageName = nil
    }

    private func clear() {
        ImageStore.delete(imageName)
        caption = ""; areaNote = ""; severity = 1; imageName = nil
        withAnimation { toast = "Cleared" }
    }
}

// MARK: - 08 Foster & Add Eggs

struct FosterView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var settings: AppSettings
    var clutchID: UUID
    @State private var type = "Eggs"
    @State private var count = 1
    @State private var atNight = true
    @State private var matchDay = 0
    @State private var toast: String? = nil
    @State private var goLockdown = false

    var body: some View {
        Group {
            if let c = store.clutch(clutchID) {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        // Night illustration
                        ZStack {
                            RoundedRectangle(cornerRadius: 24)
                                .fill(LinearGradient(colors: [Color(hex: "#2A2110"), Color(hex: "#4A3A18")],
                                                     startPoint: .top, endPoint: .bottom))
                                .frame(height: 140)
                            Image(systemName: "moon.stars.fill").foregroundColor(BF.primaryGlow)
                                .font(.system(size: 22)).offset(x: 90, y: -40)
                            HenNestIllustration(settle: 1, size: 100)
                        }

                        ScreenHeader(title: "Foster & Add Eggs",
                                     subtitle: "Slip eggs or chicks under at night — she'll accept them in the dark.",
                                     icon: "arrow.down.circle.fill")

                        BFCard {
                            VStack(spacing: 14) {
                                ChipPicker(title: "Add type", options: ["Eggs", "Chicks"],
                                           label: { $0 }, selection: $type)
                                BFStepperField(title: "Count", value: $count, range: 1...20, icon: "number")
                                BFToggleRow(title: "Add at night (recommended)", icon: "moon.fill", isOn: $atNight)
                                BFStepperField(title: "Match hatch day", value: $matchDay,
                                               range: 0...c.totalDays, icon: "calendar")
                                infoNote("Best at night so the hen wakes to a full clutch. Match the incubation day so foster eggs hatch together.")
                            }
                        }

                        VStack(spacing: 10) {
                            BFButton(title: "Add Under Hen", icon: "plus.circle.fill", kind: .primary) {
                                addFoster(c)
                            }
                            HStack(spacing: 10) {
                                BFButton(title: "Keep Add", icon: "tray.and.arrow.down.fill", kind: .ghost) {
                                    addFoster(c)
                                }
                                BFButton(title: "Clear", icon: "arrow.uturn.backward", kind: .ghost) {
                                    type = "Eggs"; count = 1; atNight = true; matchDay = 0
                                }
                            }
                            NavigationLink(destination: LockdownView(clutchID: clutchID), isActive: $goLockdown) { EmptyView() }.hidden()
                            BFButton(title: "Open Lockdown", icon: "lock.fill", kind: .action) { goLockdown = true }
                        }

                        if !c.fosterAdds.isEmpty {
                            BFCard {
                                VStack(alignment: .leading, spacing: 10) {
                                    SectionHeader(title: "Foster history", icon: "clock.fill")
                                    ForEach(c.fosterAdds.reversed()) { f in
                                        HStack(spacing: 10) {
                                            Image(systemName: f.type == "Chicks" ? "leaf.fill" : "circle.grid.2x2.fill")
                                                .foregroundColor(BF.primary)
                                            Text("\(f.count) \(f.type.lowercased()) · day \(f.matchDay)")
                                                .font(.bfCaption(13)).foregroundColor(BF.textPrimary)
                                            Spacer()
                                            Image(systemName: f.atNight ? "moon.fill" : "sun.max.fill")
                                                .foregroundColor(f.atNight ? BF.primary : BF.statusAttn)
                                                .font(.system(size: 12))
                                            Text(f.date.bfShort).font(.bfCaption(11)).foregroundColor(BF.textMuted)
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
                .navigationBarTitle("Foster", displayMode: .inline)
                .toast($toast)
            } else {
                ClutchMissing()
            }
        }
    }

    private func addFoster(_ c: Clutch) {
        settings.notify(.success)
        let f = FosterAdd(type: type, count: count, atNight: atNight, matchDay: matchDay)
        store.update(clutchID) { cl in
            cl.fosterAdds.append(f)
            if type == "Eggs" {
                let start = (cl.eggs.map { $0.number }.max() ?? 0) + 1
                for n in 0..<count { cl.eggs.append(Egg(number: start + n)) }
                cl.eggsCount = cl.eggs.count
            }
        }
        store.log("Fostered \(count) \(type.lowercased())", clutch: c, icon: "arrow.down.circle.fill")
        withAnimation { toast = "Added under hen" }
    }

    private func infoNote(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "info.circle.fill").foregroundColor(BF.primary).font(.system(size: 13))
            Text(text).font(.bfCaption(12)).foregroundColor(BF.textSecondary)
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 10).fill(BF.primary.opacity(0.08)))
    }
}
