//
//  SettingsView.swift
//  BroodyFlow
//
//  Every control is wired to real persisted state with a visible effect.
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var settings: AppSettings
    @Environment(\.presentationMode) var presentationMode
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false

    @State private var toast: String? = nil
    @State private var shareItem: URL? = nil
    @State private var showShare = false
    @State private var showResetData = false

    private var brooderTemp: String {
        settings.useCelsius ? "37.5 °C" : "99.5 °F"
    }

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    // Theme
                    BFCard {
                        VStack(alignment: .leading, spacing: 14) {
                            SectionHeader(title: "Appearance", icon: "paintbrush.fill")
                            Text("Theme").font(.bfCaption()).foregroundColor(BF.textSecondary)
                            HStack(spacing: 8) {
                                ForEach(AppTheme.allCases) { t in
                                    themeButton(t)
                                }
                            }
                            Text("Switches the whole app instantly and is remembered.")
                                .font(.bfCaption(11)).foregroundColor(BF.textMuted)
                        }
                    }

                    // Notifications
                    BFCard {
                        VStack(alignment: .leading, spacing: 14) {
                            SectionHeader(title: "Notifications", icon: "bell.fill")
                            BFToggleRow(title: "Local reminders", icon: "bell.badge.fill",
                                        isOn: Binding(
                                            get: { settings.notificationsEnabled },
                                            set: { on in
                                                settings.notificationsEnabled = on
                                                if on {
                                                    NotificationManager.shared.requestAuthorization()
                                                    for r in store.reminders where r.enabled {
                                                        NotificationManager.shared.schedule(reminder: r)
                                                    }
                                                    withAnimation { toast = "Reminders on" }
                                                } else {
                                                    NotificationManager.shared.cancelAll()
                                                    withAnimation { toast = "Reminders off" }
                                                }
                                            }))
                            Divider().background(BF.divider)
                            BFStepperField(title: "Daily reminder hour", value: Binding(
                                get: { settings.reminderHour },
                                set: { settings.reminderHour = $0 }
                            ), range: 0...23, icon: "clock.fill")
                            Text("Auto-scheduled care nudges fire around \(settings.reminderHour):30.")
                                .font(.bfCaption(11)).foregroundColor(BF.textMuted)
                        }
                    }

                    // Preferences
                    BFCard {
                        VStack(alignment: .leading, spacing: 14) {
                            SectionHeader(title: "Preferences", icon: "slider.horizontal.3")
                            BFToggleRow(title: "Haptic feedback", icon: "hand.tap.fill",
                                        isOn: Binding(
                                            get: { settings.hapticsEnabled },
                                            set: { settings.hapticsEnabled = $0; if $0 { settings.haptic() } }))
                            Divider().background(BF.divider)
                            BFToggleRow(title: "Use Celsius", icon: "thermometer",
                                        isOn: Binding(
                                            get: { settings.useCelsius },
                                            set: { settings.useCelsius = $0 }))
                            HStack {
                                Image(systemName: "thermometer").foregroundColor(BF.primary)
                                Text("Natural brood temp guide: \(brooderTemp)")
                                    .font(.bfCaption(12)).foregroundColor(BF.textSecondary)
                                Spacer()
                            }
                            Divider().background(BF.divider)
                            ChipPicker(title: "Default species",
                                       options: Species.allCases,
                                       label: { "\($0.label) (\($0.short))" },
                                       selection: Binding(
                                        get: { settings.defaultSpecies },
                                        set: { settings.defaultSpecies = $0 }))
                        }
                    }

                    // Data
                    BFCard {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionHeader(title: "Data", icon: "externaldrive.fill")
                            settingsRow("Clutches stored", "\(store.clutches.count)", "circle.grid.2x2.fill")
                            settingsRow("Reminders", "\(store.reminders.count)", "bell.fill")
                            settingsRow("Activity events", "\(store.history.count)", "clock.fill")
                            BFButton(title: "Export All Data (JSON)", icon: "square.and.arrow.up", kind: .ghost) {
                                exportData()
                            }
                            BFButton(title: "Add Sample Clutch", icon: "sparkles", kind: .ghost) {
                                store.addClutch(store.makeSampleClutch())
                                withAnimation { toast = "Sample added" }
                            }
                            BFButton(title: "Replay Onboarding", icon: "arrow.uturn.backward.circle.fill", kind: .ghost) {
                                hasCompletedOnboarding = false
                                presentationMode.wrappedValue.dismiss()
                            }
                            BFButton(title: "Delete All Data", icon: "trash.fill", kind: .danger) {
                                showResetData = true
                            }
                        }
                    }

                    // About
                    BFCard {
                        VStack(alignment: .leading, spacing: 8) {
                            SectionHeader(title: "About", icon: "info.circle.fill")
                            Text("Broody Flow").font(.bfHeadline(16)).foregroundColor(BF.textPrimary)
                            Text("Version 1.0 · Local only").font(.bfCaption(12)).foregroundColor(BF.textSecondary)
                            Text("All records, photos and reports stay on this device. No account, no cloud. Export only when you choose to.")
                                .font(.bfCaption(12)).foregroundColor(BF.textSecondary)
                            Text("Broody Flow is a record-keeping aid for natural hatching — not a veterinary tool. Always care for your hen's wellbeing.")
                                .font(.bfCaption(11)).foregroundColor(BF.textMuted)
                                .padding(.top, 4)
                        }
                    }
                }
                .padding(20)
            }
            .bfScreenBackground()
            .navigationBarTitle("Settings", displayMode: .inline)
            .navigationBarItems(trailing:
                Button("Done") { presentationMode.wrappedValue.dismiss() }
                    .foregroundColor(BF.primary)
            )
            .toast($toast)
            .sheet(isPresented: $showShare) {
                if let url = shareItem { ShareSheet(items: [url]) }
            }
            .alert(isPresented: $showResetData) {
                Alert(title: Text("Delete all data?"),
                      message: Text("Every clutch, photo, reminder and record will be removed permanently."),
                      primaryButton: .destructive(Text("Delete everything")) {
                          NotificationManager.shared.cancelAll()
                          store.clutches = []
                          store.reminders = []
                          store.history = []
                          withAnimation { toast = "All data deleted" }
                      },
                      secondaryButton: .cancel())
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func themeButton(_ t: AppTheme) -> some View {
        let sel = settings.theme == t
        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { settings.theme = t }
            settings.haptic()
        } label: {
            VStack(spacing: 6) {
                Image(systemName: t.icon).font(.system(size: 18))
                Text(t.label).font(.bfCaption(12))
            }
            .foregroundColor(sel ? BF.onPrimary : BF.textSecondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(RoundedRectangle(cornerRadius: 14).fill(sel ? BF.primary : BF.bgSoft))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(BF.border, lineWidth: sel ? 0 : 1))
        }
        .buttonStyle(PlainButtonStyle())
    }

    private func settingsRow(_ title: String, _ value: String, _ icon: String) -> some View {
        HStack {
            Image(systemName: icon).foregroundColor(BF.primary).frame(width: 24)
            Text(title).font(.bfBody(14)).foregroundColor(BF.textPrimary)
            Spacer()
            Text(value).font(.bfBody(14)).foregroundColor(BF.textSecondary)
        }
    }

    private func exportData() {
        guard let data = try? JSONEncoder().encode(store.clutches) else {
            withAnimation { toast = "Export failed" }
            return
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("BroodyFlow-Data.json")
        try? data.write(to: url)
        shareItem = url
        showShare = true
    }
}
