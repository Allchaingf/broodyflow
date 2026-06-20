//
//  HensTab.swift
//  BroodyFlow
//
//  Tab 1 — Hens hub + Broody Setup (01) + Clutch Detail master hub (15).
//

import SwiftUI

// MARK: - Shared nav row

struct HubNavRow: View {
    var icon: String
    var title: String
    var subtitle: String
    var tint: Color = BF.primary

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12).fill(tint.opacity(0.15))
                    .frame(width: 44, height: 44)
                Image(systemName: icon).foregroundColor(tint).font(.system(size: 18))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.bfHeadline(16)).foregroundColor(BF.textPrimary)
                Text(subtitle).font(.bfCaption(12)).foregroundColor(BF.textSecondary)
                    .lineLimit(1)
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundColor(BF.textMuted).font(.system(size: 13, weight: .bold))
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 16).fill(BF.card))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(BF.border, lineWidth: 1))
    }
}

// MARK: - Clutch card

struct ClutchCard: View {
    var clutch: Clutch
    var body: some View {
        BFCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    HenNestIllustration(settle: 1, showEggs: false, size: 56)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(clutch.title).font(.bfHeadline(16)).foregroundColor(BF.textPrimary)
                            .lineLimit(1)
                        Text(clutch.henID.isEmpty ? "Unnamed hen · \(clutch.species.label)"
                                                  : "\(clutch.henID) · \(clutch.species.label)")
                            .font(.bfCaption(12)).foregroundColor(BF.textSecondary)
                    }
                    Spacer()
                    StatusBadge(status: clutch.status)
                }

                // Day progress
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text("Day \(clutch.currentDay) of \(clutch.totalDays)")
                            .font(.bfCaption(12)).foregroundColor(BF.textSecondary)
                        Spacer()
                        Text(clutch.daysRemaining == 0 ? "Due now" : "\(clutch.daysRemaining)d left")
                            .font(.bfCaption(12)).foregroundColor(BF.primary)
                    }
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(BF.bgDeep).frame(height: 8)
                            Capsule().fill(BF.primaryGradient)
                                .frame(width: max(8, geo.size.width * CGFloat(clutch.progress)), height: 8)
                        }
                    }
                    .frame(height: 8)
                }

                HStack(spacing: 16) {
                    miniStat("\(clutch.liveEggs)", "live", BF.live)
                    miniStat("\(clutch.eggsCount)", "eggs", BF.primary)
                    if let h = clutch.hatch {
                        miniStat("\(h.chicksHatched)", "chicks", BF.action)
                    }
                    Spacer()
                }
            }
        }
    }

    private func miniStat(_ v: String, _ l: String, _ c: Color) -> some View {
        HStack(spacing: 4) {
            Circle().fill(c).frame(width: 7, height: 7)
            Text(v).font(.bfCaption(13)).foregroundColor(BF.textPrimary).fontWeight(.bold)
            Text(l).font(.bfCaption(11)).foregroundColor(BF.textSecondary)
        }
    }
}

// MARK: - Hens hub

struct HensTab: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var settings: AppSettings
    @State private var presentSetup = false
    @State private var pushArcID: UUID? = nil
    @State private var showSettings = false

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    // Summary
                    summary

                    // New clutch
                    Button {
                        settings.haptic()
                        presentSetup = true
                    } label: {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                            Text("Set up a broody hen")
                        }
                        .font(.bfHeadline(16))
                        .foregroundColor(BF.onPrimary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 16).fill(BF.primary))
                        .shadow(color: BF.primary.opacity(0.3), radius: 8, y: 4)
                    }

                    // Manage several broodies
                    NavigationLink(destination: MultipleBroodiesView()) {
                        HubNavRow(icon: "square.grid.2x2.fill",
                                  title: "Manage several broodies",
                                  subtitle: "Keep \(store.activeClutches.count) sitting hens organized",
                                  tint: BF.action)
                    }

                    // List
                    HStack {
                        SectionHeader(title: "Your clutches", icon: "list.bullet")
                        Spacer()
                        Text("\(store.clutches.count)")
                            .font(.bfCaption()).foregroundColor(BF.textSecondary)
                    }

                    if store.clutches.isEmpty {
                        EmptyStateCard(icon: "flame",
                                       title: "No clutches yet",
                                       message: "Set up your first broody hen to start the natural hatch cycle.")
                    } else {
                        ForEach(store.clutches) { c in
                            NavigationLink(destination: ClutchDetailView(clutchID: c.id)) {
                                ClutchCard(clutch: c)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }

                    // Hidden programmatic link to a new clutch's day arc
                    NavigationLink(
                        destination: Group {
                            if let id = pushArcID { DayArcBoardView(clutchID: id) }
                        },
                        isActive: Binding(
                            get: { pushArcID != nil },
                            set: { if !$0 { pushArcID = nil } }
                        )
                    ) { EmptyView() }.hidden()
                }
                .padding(20)
                .bfTabPadding()
            }
            .bfScreenBackground()
            .navigationBarTitle("Broody Flow", displayMode: .inline)
            .navigationBarItems(trailing:
                Button { showSettings = true } label: {
                    Image(systemName: "gearshape.fill").foregroundColor(BF.primary)
                }
            )
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .sheet(isPresented: $presentSetup) {
            BroodySetupView(onOpenArc: { id in
                pushArcID = id
            })
            .environmentObject(store)
            .environmentObject(settings)
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
                .environmentObject(store)
                .environmentObject(settings)
        }
    }

    private var summary: some View {
        BFCard {
            VStack(alignment: .leading, spacing: 14) {
                Text("This season").font(.bfHeadline(17)).foregroundColor(BF.textPrimary)
                HStack(spacing: 10) {
                    StatPill(value: "\(store.activeClutches.count)", label: "Active sits",
                             icon: "flame.fill", color: BF.primary)
                    StatPill(value: pct(store.averageHatchRate), label: "Avg hatch",
                             icon: "checkmark.seal.fill", color: BF.live)
                    StatPill(value: "\(store.totalChicks)", label: "Chicks",
                             icon: "leaf.fill", color: BF.action)
                }
                ConfidenceMeter(value: store.henReliability, label: "Hen reliability", color: BF.primary)
            }
        }
    }
}

// MARK: - 01 Broody Setup

struct BroodySetupView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var settings: AppSettings
    @Environment(\.presentationMode) var presentationMode
    var onOpenArc: (UUID) -> Void = { _ in }

    @State private var henID = ""
    @State private var eggsCount = 6
    @State private var species: Species = .chicken
    @State private var startDate = Date()
    @State private var nestLabel = ""
    @State private var title = ""
    @State private var createdID: UUID? = nil
    @State private var toast: String? = nil

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 24).fill(BF.bgSoft).frame(height: 150)
                        ZStack {
                            DayArcView(total: species.incubationDays, current: 0,
                                       milestones: [7, 14, species.incubationDays == 28 ? 25 : 18])
                                .frame(width: 130, height: 130)
                            HenNestIllustration(settle: 1, size: 96)
                        }
                    }

                    ScreenHeader(title: "Broody Setup",
                                 subtitle: "Set the hen, eggs and start date.",
                                 icon: "flame.fill")

                    BFCard {
                        VStack(spacing: 14) {
                            BFField(title: "Clutch title", placeholder: "Spring Clutch",
                                    text: $title, icon: "square.and.pencil")
                            BFField(title: "Hen ID", placeholder: "Henrietta / Box A",
                                    text: $henID, icon: "house.fill")
                            ChipPicker(title: "Species",
                                       options: Species.allCases,
                                       label: { "\($0.label) (\($0.short))" },
                                       selection: $species)
                            BFStepperField(title: "Eggs count", value: $eggsCount,
                                           range: 1...30, icon: "circle.grid.2x2.fill")
                            BFDateField(title: "Set date (day 0)", date: $startDate)
                            BFField(title: "Nest label", placeholder: "Corner box A",
                                    text: $nestLabel, icon: "mappin.circle.fill")
                        }
                    }

                    VStack(spacing: 10) {
                        BFButton(title: "Lock Clutch", icon: "lock.fill", kind: .primary) {
                            persist(); settings.notify(.success)
                            presentationMode.wrappedValue.dismiss()
                        }
                        HStack(spacing: 10) {
                            BFButton(title: "Keep Setup", icon: "tray.and.arrow.down.fill", kind: .ghost) {
                                persist(); withAnimation { toast = "Saved" }
                            }
                            BFButton(title: "Clear", icon: "arrow.uturn.backward", kind: .ghost) {
                                clear()
                            }
                        }
                        BFButton(title: "Open Day Arc", icon: "calendar", kind: .action) {
                            let id = persist()
                            presentationMode.wrappedValue.dismiss()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                                onOpenArc(id)
                            }
                        }
                    }
                }
                .padding(20)
            }
            .bfScreenBackground()
            .navigationBarTitle("New Clutch", displayMode: .inline)
            .navigationBarItems(leading:
                Button("Cancel") { presentationMode.wrappedValue.dismiss() }
                    .foregroundColor(BF.textSecondary)
            )
            .toast($toast)
            .onAppear { species = settings.defaultSpecies }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    @discardableResult
    private func persist() -> UUID {
        let finalTitle = title.isEmpty ? (henID.isEmpty ? "New Clutch" : "\(henID)'s Clutch") : title
        if let id = createdID {
            store.update(id) { cl in
                cl.title = finalTitle
                cl.henID = henID
                cl.species = species
                cl.eggsCount = eggsCount
                cl.startDate = startDate
                cl.nestLabel = nestLabel
                if cl.eggs.count != eggsCount {
                    let existing = cl.eggs
                    cl.eggs = (1...max(1, eggsCount)).map { n in
                        existing.first(where: { $0.number == n }) ?? Egg(number: n)
                    }
                }
            }
            return id
        } else {
            var c = Clutch(title: finalTitle, henID: henID, species: species,
                           eggsCount: eggsCount, startDate: startDate, nestLabel: nestLabel)
            c.eggs = (1...max(1, eggsCount)).map { Egg(number: $0) }
            store.addClutch(c)
            createdID = c.id
            return c.id
        }
    }

    private func clear() {
        henID = ""; eggsCount = 6; species = settings.defaultSpecies
        startDate = Date(); nestLabel = ""; title = ""
    }
}

// MARK: - 15 Clutch Detail (master hub)

struct ClutchDetailView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var settings: AppSettings
    @Environment(\.presentationMode) var presentationMode
    var clutchID: UUID
    @State private var toast: String? = nil
    @State private var showDelete = false

    var body: some View {
        Group {
            if let clutch = store.clutch(clutchID) {
                content(clutch)
            } else {
                EmptyStateCard(icon: "exclamationmark.triangle",
                               title: "Clutch unavailable",
                               message: "This clutch was removed.")
                    .padding()
            }
        }
        .bfScreenBackground()
        .navigationBarTitle("Clutch", displayMode: .inline)
        .toast($toast)
    }

    private func content(_ clutch: Clutch) -> some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                // Passport header
                BFCard {
                    VStack(spacing: 14) {
                        HStack(spacing: 14) {
                            ZStack {
                                DayArcView(total: clutch.totalDays, current: clutch.currentDay,
                                           milestones: [7, 14, clutch.totalDays == 28 ? 25 : 18])
                                    .frame(width: 110, height: 110)
                                HenNestIllustration(settle: 1, size: 70)
                            }
                            VStack(alignment: .leading, spacing: 6) {
                                Text(clutch.title).font(.bfHeadline(18)).foregroundColor(BF.textPrimary)
                                StatusBadge(status: clutch.status)
                                Text("Day \(clutch.currentDay) · \(clutch.daysRemaining)d left")
                                    .font(.bfCaption()).foregroundColor(BF.textSecondary)
                                Text("Due \(clutch.hatchDate.bfShort)")
                                    .font(.bfCaption()).foregroundColor(BF.primary)
                            }
                            Spacer()
                        }

                        HStack(spacing: 10) {
                            StatPill(value: "\(clutch.liveEggs)", label: "live eggs", icon: "circle.fill", color: BF.live)
                            StatPill(value: "\(clutch.clearEggs)", label: "clears", icon: "xmark.circle.fill", color: BF.danger)
                            StatPill(value: "\(clutch.eggsCount)", label: "set", icon: "circle.grid.2x2.fill", color: BF.primary)
                        }

                        statusPicker(clutch)
                    }
                }

                // Photo + notes
                BFCard {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "Clutch card", icon: "doc.text.fill")
                        if clutch.imageName != nil {
                            StoredImageView(name: clutch.imageName, height: 150)
                        }
                        if !clutch.notes.isEmpty {
                            Text(clutch.notes).font(.bfBody(14)).foregroundColor(BF.textSecondary)
                        }
                        if let b = store.binding(clutchID) {
                            BFEditor(title: "Notes", text: b.notes)
                        }
                    }
                }

                // Manage links
                SectionHeader(title: "Cycle & care", icon: "flame.fill")
                VStack(spacing: 10) {
                    ForEach(links.indices, id: \.self) { i in
                        let l = links[i]
                        NavigationLink(destination: l.dest) {
                            HubNavRow(icon: l.icon, title: l.title, subtitle: l.subtitle, tint: l.tint)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }

                // Actions
                VStack(spacing: 10) {
                    BFButton(title: "Duplicate Clutch", icon: "plus.square.on.square", kind: .ghost) {
                        store.duplicateClutch(clutchID)
                        withAnimation { toast = "Clutch duplicated" }
                    }
                    BFButton(title: "Delete Clutch", icon: "trash.fill", kind: .danger) {
                        showDelete = true
                    }
                }
            }
            .padding(20)
            .bfTabPadding()
        }
        .alert(isPresented: $showDelete) {
            Alert(title: Text("Delete this clutch?"),
                  message: Text("All records and reminders for \(clutch.title) will be removed."),
                  primaryButton: .destructive(Text("Delete")) {
                      store.deleteClutch(clutchID)
                      presentationMode.wrappedValue.dismiss()
                  },
                  secondaryButton: .cancel())
        }
    }

    private func statusPicker(_ clutch: Clutch) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Status").font(.bfCaption()).foregroundColor(BF.textSecondary)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(ClutchStatus.allCases) { s in
                        let sel = clutch.status == s
                        HStack(spacing: 5) {
                            Image(systemName: s.icon).font(.system(size: 11))
                            Text(s.label).font(.bfCaption(12))
                        }
                        .foregroundColor(sel ? .white : BF.textSecondary)
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .background(Capsule().fill(sel ? s.color : BF.bgSoft))
                        .overlay(Capsule().stroke(BF.border, lineWidth: sel ? 0 : 1))
                        .onTapGesture {
                            settings.haptic()
                            store.update(clutchID) { $0.status = s }
                            store.log("Status → \(s.label)", clutch: clutch, icon: s.icon)
                        }
                    }
                }
            }
        }
    }

    private struct CycleLink: Identifiable {
        let id = UUID()
        let icon: String
        let title: String
        let subtitle: String
        let tint: Color
        let dest: AnyView
    }

    private var links: [CycleLink] {
        [
            CycleLink(icon: "camera.fill", title: "Nest Photo Markup", subtitle: "Snap & mark the nest", tint: BF.action, dest: AnyView(NestMarkupView(clutchID: clutchID))),
            CycleLink(icon: "flame.fill", title: "Broody Check", subtitle: "Confirm she's sitting tight", tint: BF.primary, dest: AnyView(BroodyCheckView(clutchID: clutchID))),
            CycleLink(icon: "calendar", title: "Day Arc Board", subtitle: "Track days & milestones", tint: BF.primary, dest: AnyView(DayArcBoardView(clutchID: clutchID))),
            CycleLink(icon: "circle.grid.2x2.fill", title: "Eggs Under Hen", subtitle: "Number & track each egg", tint: BF.live, dest: AnyView(EggsUnderHenView(clutchID: clutchID))),
            CycleLink(icon: "flashlight.on.fill", title: "Candle Under Hen", subtitle: "Candle on day 7 & 14", tint: BF.primary, dest: AnyView(CandleView(clutchID: clutchID))),
            CycleLink(icon: "drop.fill", title: "Broody Care", subtitle: "Daily off-nest break", tint: BF.action, dest: AnyView(BroodyCareView(clutchID: clutchID))),
            CycleLink(icon: "arrow.down.circle.fill", title: "Foster & Add Eggs", subtitle: "Slip eggs/chicks at night", tint: BF.primary, dest: AnyView(FosterView(clutchID: clutchID))),
            CycleLink(icon: "lock.fill", title: "Lockdown & Hatch Watch", subtitle: "From day 18: do not disturb", tint: BF.statusAttn, dest: AnyView(LockdownView(clutchID: clutchID))),
            CycleLink(icon: "checkmark.seal.fill", title: "Hatch Log", subtitle: "Log chicks & unhatched", tint: BF.live, dest: AnyView(HatchLogView(clutchID: clutchID))),
            CycleLink(icon: "leaf.fill", title: "Chick & Hen Integration", subtitle: "Raise chicks safely", tint: BF.live, dest: AnyView(IntegrationView(clutchID: clutchID))),
            CycleLink(icon: "shield.fill", title: "Predator & Safety", subtitle: "Keep the sitting hen safe", tint: BF.danger, dest: AnyView(PredatorSafetyView(clutchID: clutchID))),
            CycleLink(icon: "cross.case.fill", title: "Health Watch", subtitle: "Weight, mites & recovery", tint: BF.action, dest: AnyView(HealthWatchView(clutchID: clutchID))),
            CycleLink(icon: "checkmark.shield.fill", title: "Approval & Records", subtitle: "Sign off the hatch", tint: BF.primary, dest: AnyView(ApprovalView(clutchID: clutchID)))
        ]
    }
}
