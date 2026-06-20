//
//  ReportsTab.swift
//  BroodyFlow
//
//  Tab 5 — Reports hub (analytics + history) + Reports & Export (18),
//  Reminders Center (16), Approval & Records (17).
//

import SwiftUI

// MARK: - Reports hub

struct ReportsTab: View {
    @EnvironmentObject var store: Store

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    ScreenHeader(title: "Reports",
                                 subtitle: "Analytics, reminders and local records.",
                                 icon: "chart.bar.fill")

                    // Analytics
                    BFCard {
                        VStack(alignment: .leading, spacing: 14) {
                            SectionHeader(title: "Season analytics", icon: "chart.pie.fill")
                            HStack(spacing: 10) {
                                StatPill(value: pct(store.averageHatchRate), label: "Avg hatch", icon: "checkmark.seal.fill", color: BF.live)
                                StatPill(value: "\(store.totalChicks)", label: "Chicks", icon: "leaf.fill", color: BF.action)
                                StatPill(value: "\(store.totalEggsSet)", label: "Eggs set", icon: "circle.grid.2x2.fill", color: BF.primary)
                            }
                            ConfidenceMeter(value: store.henReliability, label: "Hen reliability", color: BF.primary)
                            ConfidenceMeter(value: timeliness, label: "Candling/lockdown timeliness", color: BF.action)
                        }
                    }

                    // Links
                    NavigationLink(destination: ReportsExportView()) {
                        HubNavRow(icon: "doc.text.fill", title: "Reports & Export",
                                  subtitle: "Build a clean report or PDF", tint: BF.primary)
                    }
                    NavigationLink(destination: RemindersView()) {
                        HubNavRow(icon: "bell.fill", title: "Reminders Center",
                                  subtitle: "\(store.reminders.filter { $0.enabled }.count) active nudges", tint: BF.action)
                    }

                    // Sign-offs
                    SectionHeader(title: "Approval & records", icon: "checkmark.shield.fill")
                    if store.clutches.isEmpty {
                        EmptyStateCard(icon: "doc.text",
                                       title: "Nothing to report yet",
                                       message: "Create clutches to build reports and sign off hatch results.")
                    } else {
                        ForEach(store.clutches) { c in
                            NavigationLink(destination: ApprovalView(clutchID: c.id)) {
                                HStack(spacing: 12) {
                                    Image(systemName: c.approval?.approved == true ? "checkmark.seal.fill" : "square.and.pencil")
                                        .foregroundColor(c.approval?.approved == true ? BF.live : BF.primary)
                                        .frame(width: 30)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(c.title).font(.bfBody(14)).foregroundColor(BF.textPrimary).lineLimit(1)
                                        Text(c.approval?.approved == true ? "Signed off · \(c.approval?.result ?? "")" : "Not signed off")
                                            .font(.bfCaption(11)).foregroundColor(BF.textSecondary)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right").foregroundColor(BF.textMuted).font(.system(size: 12, weight: .bold))
                                }
                                .padding(12)
                                .background(RoundedRectangle(cornerRadius: 14).fill(BF.card))
                                .overlay(RoundedRectangle(cornerRadius: 14).stroke(BF.border, lineWidth: 1))
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }

                    // History feed
                    if !store.history.isEmpty {
                        SectionHeader(title: "Recent activity", icon: "clock.fill")
                        BFCard {
                            VStack(alignment: .leading, spacing: 0) {
                                ForEach(store.history.prefix(12)) { e in
                                    HStack(spacing: 10) {
                                        Image(systemName: e.icon).foregroundColor(BF.primary).font(.system(size: 14)).frame(width: 22)
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(e.text).font(.bfCaption(13)).foregroundColor(BF.textPrimary)
                                            Text(e.clutchTitle).font(.bfCaption(10)).foregroundColor(BF.textSecondary)
                                        }
                                        Spacer()
                                        Text(e.date.bfShort).font(.bfCaption(10)).foregroundColor(BF.textMuted)
                                    }
                                    .padding(.vertical, 7)
                                    if e.id != store.history.prefix(12).last?.id {
                                        Divider().background(BF.divider)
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
            .navigationBarTitle("Reports", displayMode: .inline)
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private var timeliness: Double {
        let candled = store.clutches.filter { !$0.candlingLogs.isEmpty }.count
        let total = max(1, store.clutches.count)
        return Double(candled) / Double(total)
    }
}

// MARK: - 18 Reports & Export

struct ReportsExportView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var settings: AppSettings
    @Environment(\.presentationMode) var presentationMode

    @State private var scopeAll = true
    @State private var selectedClutch: UUID? = nil
    @State private var incDays = true
    @State private var incCandling = true
    @State private var incCare = true
    @State private var incHatch = true
    @State private var notes = ""
    @State private var preview: [String] = []
    @State private var shareItem: URL? = nil
    @State private var showShare = false
    @State private var toast: String? = nil

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                ScreenHeader(title: "Reports & Export",
                             subtitle: "Build a clean local report or PDF.",
                             icon: "doc.text.fill")

                BFCard {
                    VStack(alignment: .leading, spacing: 14) {
                        SectionHeader(title: "Scope", icon: "slider.horizontal.3")
                        BFToggleRow(title: "All clutches", icon: "square.grid.2x2.fill", isOn: $scopeAll)
                        if !scopeAll {
                            Text("Choose a clutch").font(.bfCaption()).foregroundColor(BF.textSecondary)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(store.clutches) { c in
                                        let sel = selectedClutch == c.id
                                        Text(c.title)
                                            .font(.bfCaption(12)).lineLimit(1)
                                            .foregroundColor(sel ? BF.onPrimary : BF.textSecondary)
                                            .padding(.horizontal, 12).padding(.vertical, 8)
                                            .background(Capsule().fill(sel ? BF.primary : BF.bgSoft))
                                            .overlay(Capsule().stroke(BF.border, lineWidth: sel ? 0 : 1))
                                            .onTapGesture { selectedClutch = c.id }
                                    }
                                }
                            }
                        }
                    }
                }

                BFCard {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "Include sections", icon: "list.bullet")
                        BFToggleRow(title: "Days & milestones", icon: "calendar", isOn: $incDays)
                        BFToggleRow(title: "Candling results", icon: "flashlight.on.fill", isOn: $incCandling)
                        BFToggleRow(title: "Care log", icon: "drop.fill", isOn: $incCare)
                        BFToggleRow(title: "Hatch results", icon: "checkmark.seal.fill", isOn: $incHatch)
                        BFEditor(title: "Notes", text: $notes)
                    }
                }

                VStack(spacing: 10) {
                    BFButton(title: "Generate Report", icon: "doc.text.magnifyingglass", kind: .primary) {
                        preview = buildLines()
                        withAnimation { toast = "Report generated" }
                    }
                    HStack(spacing: 10) {
                        BFButton(title: "Export PDF", icon: "square.and.arrow.up", kind: .action) {
                            exportPDF()
                        }
                        BFButton(title: "Share Locally", icon: "square.and.arrow.up.fill", kind: .ghost) {
                            shareText()
                        }
                    }
                    BFButton(title: "Back to Hens", icon: "house.fill", kind: .ghost) {
                        presentationMode.wrappedValue.dismiss()
                    }
                }

                if !preview.isEmpty {
                    BFCard {
                        VStack(alignment: .leading, spacing: 8) {
                            SectionHeader(title: "Preview", icon: "doc.text.fill")
                            ForEach(Array(preview.enumerated()), id: \.offset) { _, line in
                                Text(line).font(.bfCaption(12)).foregroundColor(BF.textSecondary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                    }
                }
            }
            .padding(20)
            .bfTabPadding()
        }
        .bfScreenBackground()
        .navigationBarTitle("Reports", displayMode: .inline)
        .toast($toast)
        .sheet(isPresented: $showShare) {
            if let url = shareItem {
                ShareSheet(items: [url])
            }
        }
    }

    private var targetClutches: [Clutch] {
        if scopeAll { return store.clutches }
        if let id = selectedClutch, let c = store.clutch(id) { return [c] }
        return store.clutches
    }

    private func buildSections() -> [(String, [String])] {
        var sections: [(String, [String])] = []
        sections.append(("Summary", [
            "Clutches: \(targetClutches.count)",
            "Average hatch rate: \(pct(store.averageHatchRate))",
            "Total chicks: \(store.totalChicks)",
            "Hen reliability: \(pct(store.henReliability))"
        ]))
        for c in targetClutches {
            var lines: [String] = [
                "Hen: \(c.henID.isEmpty ? "—" : c.henID) · \(c.species.label)",
                "Status: \(c.status.label) · Day \(c.currentDay)/\(c.totalDays)",
                "Eggs set: \(c.eggsCount) · live: \(c.liveEggs) · clear: \(c.clearEggs)"
            ]
            if incDays {
                lines.append("Set \(c.startDate.bfMedium) · due \(c.hatchDate.bfMedium)")
            }
            if incCandling {
                lines.append("Candling logs: \(c.candlingLogs.count)")
            }
            if incCare {
                lines.append("Care logs: \(c.careLogs.count) · reliability \(pct(c.careReliability))")
            }
            if incHatch, let h = c.hatch {
                lines.append("Hatched: \(h.chicksHatched) · unhatched: \(h.unhatched) · rate \(pct(c.hatchRate))")
            }
            if let a = c.approval, a.approved {
                lines.append("Signed off: \(a.result) by \(a.reviewer.isEmpty ? "—" : a.reviewer)")
            }
            sections.append((c.title, lines))
        }
        if !notes.isEmpty { sections.append(("Notes", [notes])) }
        return sections
    }

    private func buildLines() -> [String] {
        var out: [String] = []
        for (heading, lines) in buildSections() {
            out.append("— \(heading) —")
            out.append(contentsOf: lines)
            out.append("")
        }
        return out
    }

    private func exportPDF() {
        if let url = PDFBuilder.build(title: "Broody Hatch Report", sections: buildSections()) {
            shareItem = url
            showShare = true
            settings.notify(.success)
        } else {
            withAnimation { toast = "Could not build PDF" }
        }
    }

    private func shareText() {
        let text = buildLines().joined(separator: "\n")
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("BroodyFlow-Report.txt")
        try? text.write(to: url, atomically: true, encoding: .utf8)
        shareItem = url
        showShare = true
    }
}

// MARK: - 16 Reminders Center

struct RemindersView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var settings: AppSettings

    @State private var type: ReminderType = .offNest
    @State private var when = Date().addingTimeInterval(3600)
    @State private var clutchID: UUID? = nil
    @State private var repeats = false
    @State private var toast: String? = nil
    @State private var authDenied = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                ScreenHeader(title: "Reminders Center",
                             subtitle: "Local nudges across the sit.",
                             icon: "bell.fill")

                if authDenied {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "bell.slash.fill").foregroundColor(BF.danger)
                        Text("Notifications are off. Enable them in iOS Settings to receive nudges.")
                            .font(.bfCaption(12)).foregroundColor(BF.textPrimary)
                    }
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 12).fill(BF.danger.opacity(0.10)))
                }

                BFCard {
                    VStack(alignment: .leading, spacing: 14) {
                        SectionHeader(title: "New reminder", icon: "plus.circle.fill")
                        Text("Reminder type").font(.bfCaption()).foregroundColor(BF.textSecondary)
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 2), spacing: 8) {
                            ForEach(ReminderType.allCases) { t in
                                let sel = type == t
                                HStack(spacing: 6) {
                                    Image(systemName: t.icon).font(.system(size: 12))
                                    Text(t.label).font(.bfCaption(11)).lineLimit(1)
                                }
                                .foregroundColor(sel ? .white : BF.textSecondary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(RoundedRectangle(cornerRadius: 10).fill(sel ? t.color : BF.bgSoft))
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(BF.border, lineWidth: sel ? 0 : 1))
                                .onTapGesture { withAnimation { type = t } }
                            }
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Text("When").font(.bfCaption()).foregroundColor(BF.textSecondary)
                            DatePicker("", selection: $when, displayedComponents: repeats ? .hourAndMinute : [.date, .hourAndMinute])
                                .labelsHidden()
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        if !store.clutches.isEmpty {
                            Text("Clutch (optional)").font(.bfCaption()).foregroundColor(BF.textSecondary)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    chipForClutch(nil, title: "None")
                                    ForEach(store.clutches) { c in chipForClutch(c.id, title: c.title) }
                                }
                            }
                        }

                        BFToggleRow(title: "Repeat daily", icon: "arrow.clockwise", isOn: $repeats)
                    }
                }

                VStack(spacing: 10) {
                    BFButton(title: "Add Reminder", icon: "bell.badge.fill", kind: .primary) { add() }
                    HStack(spacing: 10) {
                        BFButton(title: "Keep Reminders", icon: "tray.and.arrow.down.fill", kind: .ghost) {
                            withAnimation { toast = "Saved" }
                        }
                        BFButton(title: "Clear Fields", icon: "arrow.uturn.backward", kind: .ghost) {
                            type = .offNest; when = Date().addingTimeInterval(3600); clutchID = nil; repeats = false
                        }
                    }
                }

                // List
                SectionHeader(title: "Scheduled", icon: "list.bullet")
                if store.reminders.isEmpty {
                    EmptyStateCard(icon: "bell",
                                   title: "No reminders",
                                   message: "Add nudges for off-nest breaks, candling, lockdown and hatch day.")
                } else {
                    ForEach(store.reminders) { r in reminderRow(r) }
                }
            }
            .padding(20)
            .bfTabPadding()
        }
        .bfScreenBackground()
        .navigationBarTitle("Reminders", displayMode: .inline)
        .toast($toast)
        .onAppear {
            NotificationManager.shared.authorizationStatus { status in
                authDenied = (status == .denied)
                if status == .notDetermined {
                    NotificationManager.shared.requestAuthorization { granted in authDenied = !granted }
                }
            }
        }
    }

    private func chipForClutch(_ id: UUID?, title: String) -> some View {
        let sel = clutchID == id
        return Text(title)
            .font(.bfCaption(12)).lineLimit(1)
            .foregroundColor(sel ? BF.onPrimary : BF.textSecondary)
            .padding(.horizontal, 12).padding(.vertical, 8)
            .background(Capsule().fill(sel ? BF.primary : BF.bgSoft))
            .overlay(Capsule().stroke(BF.border, lineWidth: sel ? 0 : 1))
            .onTapGesture { clutchID = id }
    }

    private func reminderRow(_ r: ReminderItem) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(r.type.color.opacity(0.16)).frame(width: 38, height: 38)
                Image(systemName: r.type.icon).foregroundColor(r.type.color).font(.system(size: 15))
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(r.type.label).font(.bfBody(14)).foregroundColor(BF.textPrimary)
                Text("\(r.repeats ? "Daily · " : "")\(r.fireDate.bfDateTime)\(r.clutchTitle.isEmpty ? "" : " · \(r.clutchTitle)")")
                    .font(.bfCaption(11)).foregroundColor(BF.textSecondary).lineLimit(1)
            }
            Spacer()
            Toggle("", isOn: Binding(
                get: { r.enabled },
                set: { _ in store.toggleReminder(r.id) }
            )).labelsHidden().toggleStyle(SwitchToggleStyle(tint: BF.primary))
            Button {
                store.deleteReminder(r.id)
            } label: {
                Image(systemName: "trash.fill").foregroundColor(BF.danger).font(.system(size: 14))
            }
            .buttonStyle(PlainButtonStyle())
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 14).fill(BF.card))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(BF.border, lineWidth: 1))
    }

    private func add() {
        settings.notify(.success)
        let title = clutchID.flatMap { store.clutch($0)?.title } ?? ""
        let r = ReminderItem(type: type, clutchID: clutchID, clutchTitle: title,
                             fireDate: when, repeats: repeats)
        store.addReminder(r)
        withAnimation { toast = "Reminder scheduled" }
    }
}

// MARK: - 17 Approval & Records

struct ApprovalView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var settings: AppSettings
    var clutchID: UUID
    @State private var reviewer = ""
    @State private var result = "Successful"
    @State private var comment = ""
    @State private var signature: [CGPointCodable] = []
    @State private var date = Date()
    @State private var toast: String? = nil
    @State private var goReports = false
    @State private var loaded = false

    private let results = ["Successful", "Partial", "Failed"]

    var body: some View {
        Group {
            if let c = store.clutch(clutchID) {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        if c.approval?.approved == true {
                            HStack(spacing: 10) {
                                Image(systemName: "checkmark.seal.fill").foregroundColor(.white).font(.system(size: 22))
                                Text("Signed off · \(c.approval?.result ?? "")")
                                    .font(.bfHeadline(15)).foregroundColor(.white)
                                Spacer()
                                Text((c.approval?.date ?? Date()).bfShort).font(.bfCaption(12)).foregroundColor(.white.opacity(0.9))
                            }
                            .padding(16)
                            .background(RoundedRectangle(cornerRadius: 18).fill(BF.live))
                        }

                        ScreenHeader(title: "Approval & Records",
                                     subtitle: "Record the hatch result and sign off.",
                                     icon: "checkmark.shield.fill")

                        // Result thumbnails (evidence)
                        BFCard {
                            VStack(alignment: .leading, spacing: 12) {
                                SectionHeader(title: c.title, icon: "doc.text.fill")
                                HStack(spacing: 12) {
                                    resultStat("\(c.hatch?.chicksHatched ?? 0)", "chicks", BF.live)
                                    resultStat(pct(c.hatchRate), "rate", BF.primary)
                                    resultStat("\(c.eggsCount)", "set", BF.action)
                                }
                            }
                        }

                        BFCard {
                            VStack(alignment: .leading, spacing: 14) {
                                BFField(title: "Reviewer", placeholder: "Your name", text: $reviewer, icon: "person.fill")
                                Text("Result").font(.bfCaption()).foregroundColor(BF.textSecondary)
                                HStack(spacing: 8) {
                                    ForEach(results, id: \.self) { r in
                                        let sel = result == r
                                        let color: Color = r == "Successful" ? BF.live : (r == "Partial" ? BF.statusAttn : BF.danger)
                                        Text(r).font(.bfCaption(12))
                                            .foregroundColor(sel ? .white : BF.textSecondary)
                                            .frame(maxWidth: .infinity).padding(.vertical, 10)
                                            .background(RoundedRectangle(cornerRadius: 10).fill(sel ? color : BF.bgSoft))
                                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(BF.border, lineWidth: sel ? 0 : 1))
                                            .onTapGesture { withAnimation { result = r } }
                                    }
                                }
                                BFField(title: "Comment", placeholder: "Notes on the hatch", text: $comment, icon: "text.bubble.fill")
                                Text("Signature").font(.bfCaption()).foregroundColor(BF.textSecondary)
                                SignaturePad(points: $signature)
                                Button {
                                    signature = []
                                } label: {
                                    Text("Clear signature").font(.bfCaption(12)).foregroundColor(BF.primary)
                                }
                                BFDateField(title: "Date", date: $date)
                            }
                        }

                        VStack(spacing: 10) {
                            BFButton(title: "Approve Result", icon: "checkmark.seal.fill", kind: .live) { approve(c, approved: true) }
                            HStack(spacing: 10) {
                                BFButton(title: "Keep Record", icon: "tray.and.arrow.down.fill", kind: .ghost) { approve(c, approved: false) }
                                BFButton(title: "Clear", icon: "arrow.uturn.backward", kind: .ghost) {
                                    reviewer = ""; result = "Successful"; comment = ""; signature = []; date = Date()
                                }
                            }
                            NavigationLink(destination: ReportsExportView(), isActive: $goReports) { EmptyView() }.hidden()
                            BFButton(title: "Open Reports", icon: "doc.text.fill", kind: .action) { goReports = true }
                        }
                    }
                    .padding(20)
                    .bfTabPadding()
                }
                .bfScreenBackground()
                .navigationBarTitle("Approval", displayMode: .inline)
                .toast($toast)
                .onAppear {
                    if !loaded, let a = c.approval {
                        reviewer = a.reviewer; result = a.result; comment = a.comment
                        signature = a.signaturePoints; date = a.date
                    }
                    loaded = true
                }
            } else {
                ClutchMissing()
            }
        }
    }

    private func resultStat(_ v: String, _ l: String, _ color: Color) -> some View {
        VStack(spacing: 4) {
            Text(v).font(.bfHeadline(18)).foregroundColor(color)
            Text(l).font(.bfCaption(11)).foregroundColor(BF.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 12).fill(BF.bgSoft))
    }

    private func approve(_ c: Clutch, approved: Bool) {
        settings.notify(.success)
        store.update(clutchID) { cl in
            cl.approval = Approval(reviewer: reviewer, result: result, comment: comment,
                                   signaturePoints: signature, date: date, approved: approved)
            if approved { cl.status = .completed }
        }
        store.log(approved ? "Result approved: \(result)" : "Record kept", clutch: c, icon: "checkmark.shield.fill")
        withAnimation { toast = approved ? "Result approved" : "Record kept" }
    }
}
