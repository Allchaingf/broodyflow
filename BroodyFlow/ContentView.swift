//
//  ContentView.swift
//  BroodyFlow
//
//  Root flow coordinator: Splash → (first launch) Onboarding → Main tabs.
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var settings: AppSettings
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false

    @State private var showSplash = true

    var body: some View {
        ZStack {
            if showSplash {
                LaunchView {
                    withAnimation(.easeInOut(duration: 0.4)) { showSplash = false }
                }
                .transition(.opacity)
            } else if !hasCompletedOnboarding {
                OnboardingView()
                    .transition(.opacity)
            } else {
                MainTabView()
                    .transition(.opacity)
            }
        }
    }
}

// MARK: - Main tabs

enum BFTab: Int, CaseIterable {
    case hens, clutch, days, chicks, reports
    var title: String {
        switch self {
        case .hens: return "Hens"
        case .clutch: return "Clutch"
        case .days: return "Days"
        case .chicks: return "Chicks"
        case .reports: return "Reports"
        }
    }
    var icon: String {
        switch self {
        case .hens: return "house.fill"
        case .clutch: return "circle.grid.2x2.fill"
        case .days: return "calendar"
        case .chicks: return "leaf.fill"
        case .reports: return "chart.bar.fill"
        }
    }
}

struct MainTabView: View {
    @State private var tab: BFTab = .hens

    var body: some View {
        ZStack(alignment: .bottom) {
            BF.bg.ignoresSafeArea()

            Group {
                switch tab {
                case .hens:    HensTab()
                case .clutch:  ClutchTab()
                case .days:    DaysTab()
                case .chicks:  ChicksTab()
                case .reports: ReportsTab()
                }
            }

            BFTabBar(selection: $tab)
        }
    }
}

// MARK: - Custom tab bar

struct BFTabBar: View {
    @Binding var selection: BFTab
    @EnvironmentObject var settings: AppSettings

    var body: some View {
        HStack(spacing: 0) {
            ForEach(BFTab.allCases, id: \.self) { t in
                let sel = t == selection
                Button {
                    settings.haptic()
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { selection = t }
                } label: {
                    VStack(spacing: 4) {
                        ZStack {
                            if sel {
                                Circle().fill(BF.primary.opacity(0.18))
                                    .frame(width: 40, height: 40)
                            }
                            if t == .chicks {
                                ChickView(size: 24)
                                    .opacity(sel ? 1 : 0.55)
                                    .saturation(sel ? 1 : 0.4)
                            } else {
                                Image(systemName: t.icon)
                                    .font(.system(size: 19, weight: sel ? .bold : .regular))
                                    .foregroundColor(sel ? BF.primary : BF.textMuted)
                            }
                        }
                        .frame(height: 40)
                        Text(t.title)
                            .font(.system(size: 10, weight: sel ? .bold : .medium, design: .rounded))
                            .foregroundColor(sel ? BF.primary : BF.textMuted)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(.top, 8)
        .padding(.bottom, 6)
        .background(
            BF.card
                .overlay(Rectangle().fill(BF.border).frame(height: 1), alignment: .top)
                .ignoresSafeArea(edges: .bottom)
        )
    }
}

// Shared bottom inset so floating tab bar never covers content.
extension View {
    func bfTabPadding() -> some View { self.padding(.bottom, 96) }
}
