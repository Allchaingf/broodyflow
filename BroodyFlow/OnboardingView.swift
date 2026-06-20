//
//  OnboardingView.swift
//  BroodyFlow
//
//  5-screen "nest-timer" onboarding. Each screen has a unique illustrated
//  scene and a distinct interactive gesture:
//   O1 tap, O2 drag, O3 tilt/gyro parallax, O4 long-press, O5 double-tap.
//  Loops + motion updates are stopped on disappear.
//

import SwiftUI
import CoreMotion

final class OnboardData: ObservableObject {
    @Published var goal: String = "Let Hen Hatch"
    @Published var commitment: Double = 0.5
    @Published var species: Species = .chicken
    @Published var eggs: Int = 6
    @Published var separateNest: Bool = true
    @Published var workspace: String = "Backyard Coop"
    @Published var firstChoice: String = "Use Sample"
    @Published var clutchTitle: String = "Spring Clutch"
}

struct OnboardingView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var settings: AppSettings
    @AppStorage("hasCompletedOnboarding") private var done = false

    @StateObject private var data = OnboardData()
    @State private var page = 0

    private let lastPage = 4

    var body: some View {
        ZStack {
            BF.bgGradient.ignoresSafeArea()

            VStack(spacing: 0) {
                // Top bar: skip
                HStack {
                    Spacer()
                    Button("Skip") { finish() }
                        .font(.bfCaption(14))
                        .foregroundColor(BF.textSecondary)
                        .padding(.trailing, 20).padding(.top, 8)
                }

                TabView(selection: $page) {
                    O1Goal(data: data).tag(0)
                    O2Confirm(data: data).tag(1)
                    O3Clutch(data: data).tag(2)
                    O4Context(data: data).tag(3)
                    O5First(data: data).tag(4)
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
                .animation(.spring(response: 0.5, dampingFraction: 0.85), value: page)

                // Dots
                HStack(spacing: 8) {
                    ForEach(0...lastPage, id: \.self) { i in
                        Capsule()
                            .fill(i == page ? BF.primary : BF.border)
                            .frame(width: i == page ? 22 : 8, height: 8)
                            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: page)
                    }
                }
                .padding(.vertical, 14)

                // Bottom controls
                HStack(spacing: 12) {
                    if page > 0 {
                        Button(action: { withAnimation { page -= 1 } }) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(BF.primary)
                                .frame(width: 52, height: 52)
                                .background(Circle().stroke(BF.primary, lineWidth: 1.5))
                        }
                    }
                    BFButton(title: page == lastPage ? "Create Clutch Record" : nextTitle,
                             icon: page == lastPage ? "checkmark.seal.fill" : "arrow.right",
                             kind: page == lastPage ? .live : .primary) {
                        settings.haptic()
                        if page == lastPage { finish() }
                        else { withAnimation { page += 1 } }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
        }
    }

    private var nextTitle: String {
        switch page {
        case 0: return "Enter Let Hen Hatch"
        case 1: return "Confirm Broody"
        case 2: return "Set Clutch"
        case 3: return "Set Context"
        default: return "Next"
        }
    }

    private func finish() {
        // Apply collected defaults + optional first clutch.
        settings.defaultSpecies = data.species
        switch data.firstChoice {
        case "Use Sample":
            store.addClutch(store.makeSampleClutch())
        case "Create Now":
            var c = Clutch(title: data.clutchTitle.isEmpty ? "First Clutch" : data.clutchTitle,
                           henID: "",
                           species: data.species,
                           eggsCount: data.eggs,
                           startDate: Date(),
                           nestLabel: data.workspace)
            c.separateNest = data.separateNest
            store.addClutch(c)
        default:
            break
        }
        NotificationManager.shared.requestAuthorization()
        withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) { done = true }
    }
}

// MARK: - O1 Goal (tap to trigger)

private struct O1Goal: View {
    @ObservedObject var data: OnboardData
    @State private var bounce = false
    @State private var feathers: [Feather] = []
    @State private var loop = false

    private let goals = ["Let Hen Hatch", "Foster Eggs", "Manage Several"]
    private let icons = ["flame.fill", "arrow.down.circle.fill", "square.grid.2x2.fill"]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 22) {
                // Scene
                ZStack {
                    Circle().fill(BF.primary.opacity(0.10))
                        .frame(width: 200, height: 200)
                        .scaleEffect(loop ? 1.06 : 1)
                    ForEach(feathers) { f in
                        Image(systemName: "leaf.fill")
                            .foregroundColor(BF.primaryGlow)
                            .font(.system(size: 16))
                            .offset(x: f.x, y: f.y)
                            .opacity(f.opacity)
                            .rotationEffect(.degrees(f.rot))
                    }
                    HenNestIllustration(settle: 1, size: 150)
                        .scaleEffect(bounce ? 1.08 : 1)
                }
                .frame(height: 220)
                .onTapGesture { tapHen() }

                Text("Tap the hen 🐔")
                    .font(.bfCaption(13)).foregroundColor(BF.textMuted)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Broody Sit Entry").font(.bfTitle()).foregroundColor(BF.textPrimary)
                    Text("Turn a broody hen into a clear hatch plan. No account needed.")
                        .font(.bfBody()).foregroundColor(BF.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(spacing: 10) {
                    ForEach(Array(goals.enumerated()), id: \.offset) { idx, g in
                        goalCard(g, icon: icons[idx])
                    }
                }
            }
            .padding(20)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) { loop = true }
        }
        .onDisappear { loop = false }
    }

    private func goalCard(_ title: String, icon: String) -> some View {
        let sel = data.goal == title
        return HStack(spacing: 12) {
            ZStack {
                Circle().fill((sel ? BF.primary : BF.textMuted).opacity(0.15)).frame(width: 40, height: 40)
                Image(systemName: icon).foregroundColor(sel ? BF.primary : BF.textMuted)
            }
            Text(title).font(.bfHeadline(16)).foregroundColor(BF.textPrimary)
            Spacer()
            if sel { Image(systemName: "checkmark.circle.fill").foregroundColor(BF.primary) }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 16).fill(sel ? BF.primary.opacity(0.08) : BF.card))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(sel ? BF.primary : BF.border, lineWidth: sel ? 2 : 1))
        .onTapGesture {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { data.goal = title }
        }
    }

    private func tapHen() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.4)) { bounce = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { bounce = false }
        }
        // Feather burst
        feathers = (0..<8).map { _ in Feather() }
        for i in feathers.indices {
            let angle = Double.random(in: 0..<360) * .pi / 180
            withAnimation(.easeOut(duration: 0.9)) {
                feathers[i].x = CGFloat(cos(angle)) * CGFloat.random(in: 80...140)
                feathers[i].y = CGFloat(sin(angle)) * CGFloat.random(in: 80...140)
                feathers[i].opacity = 0
                feathers[i].rot = Double.random(in: -180...180)
            }
        }
    }
}

private struct Feather: Identifiable {
    let id = UUID()
    var x: CGFloat = 0
    var y: CGFloat = 0
    var opacity: Double = 1
    var rot: Double = 0
}

// MARK: - O2 Confirm (drag gesture)

private struct O2Confirm: View {
    @ObservedObject var data: OnboardData
    @State private var knob: CGFloat = 0
    @State private var staysOvernight = true
    @State private var puffs = true
    @State private var plucked = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 22) {
                // Scene: hen puffs as commitment rises
                ZStack {
                    RoundedRectangle(cornerRadius: 30).fill(BF.bgSoft)
                        .frame(height: 190)
                    HenNestIllustration(settle: CGFloat(data.commitment), size: 150)
                }
                .padding(.top, 6)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Confirm Broody").font(.bfTitle()).foregroundColor(BF.textPrimary)
                    Text("Make sure she's truly committed to sit. Drag to set her commitment.")
                        .font(.bfBody()).foregroundColor(BF.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                // Drag slider
                BFCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Commitment").font(.bfCaption()).foregroundColor(BF.textSecondary)
                        GeometryReader { geo in
                            let w = geo.size.width - 36
                            ZStack(alignment: .leading) {
                                Capsule().fill(BF.bgDeep).frame(height: 12)
                                Capsule().fill(BF.primaryGradient)
                                    .frame(width: max(18, knob), height: 12)
                                Circle().fill(BF.primary)
                                    .frame(width: 34, height: 34)
                                    .overlay(Image(systemName: "flame.fill").foregroundColor(.white).font(.system(size: 13)))
                                    .shadow(color: BF.amberGlow, radius: 6)
                                    .offset(x: min(max(0, knob - 17), w))
                                    .gesture(
                                        DragGesture()
                                            .onChanged { v in
                                                knob = min(max(0, v.location.x), w)
                                                data.commitment = Double(knob / w)
                                            }
                                    )
                            }
                            .frame(height: 34)
                            .onAppear { knob = CGFloat(data.commitment) * w }
                        }
                        .frame(height: 34)
                        ConfidenceMeter(value: data.commitment, label: "She's committed", color: BF.live)
                    }
                }

                BFCard {
                    VStack(spacing: 14) {
                        BFToggleRow(title: "Stays on nest overnight", icon: "moon.fill", isOn: $staysOvernight)
                        Divider().background(BF.divider)
                        BFToggleRow(title: "Puffs up / growls", icon: "flame.fill", isOn: $puffs)
                        Divider().background(BF.divider)
                        BFToggleRow(title: "Plucked breast feathers", icon: "leaf.fill", isOn: $plucked, tint: BF.live)
                    }
                }
            }
            .padding(20)
        }
    }
}

// MARK: - O3 Clutch (tilt / gyro parallax)

private struct O3Clutch: View {
    @ObservedObject var data: OnboardData
    @StateObject private var motion = MotionParallax()

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 22) {
                // Parallax scene — tilt the phone to shift layers
                ZStack {
                    RoundedRectangle(cornerRadius: 30)
                        .fill(LinearGradient(colors: [BF.bgSoft, BF.bgDeep], startPoint: .top, endPoint: .bottom))
                        .frame(height: 210)
                    DayArcView(total: data.species.incubationDays,
                               current: data.species.incubationDays / 3,
                               milestones: [7, 14, data.species.incubationDays == 28 ? 25 : 18])
                        .frame(width: 170, height: 170)
                        .offset(x: motion.x * 0.6, y: motion.y * 0.6)
                    HenNestIllustration(settle: 1, size: 120)
                        .offset(x: motion.x * 1.6, y: motion.y * 1.6 + 6)
                }

                Text("Tilt your phone to feel the nest 📱")
                    .font(.bfCaption(13)).foregroundColor(BF.textMuted)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Clutch & Species").font(.bfTitle()).foregroundColor(BF.textPrimary)
                    Text("Set the clutch size and species. The day arc adjusts to 21 or 28 days.")
                        .font(.bfBody()).foregroundColor(BF.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                BFCard {
                    VStack(spacing: 16) {
                        ChipPicker(title: "Species",
                                   options: Species.allCases,
                                   label: { "\($0.label) (\($0.short))" },
                                   selection: $data.species)
                        BFStepperField(title: "Eggs under hen", value: $data.eggs,
                                       range: 1...24, icon: "circle.grid.2x2.fill")
                    }
                }
            }
            .padding(20)
        }
        .onAppear { motion.start() }
        .onDisappear { motion.stop() }
    }
}

/// Gyro/accelerometer parallax helper. No permission needed; safe on simulator.
final class MotionParallax: ObservableObject {
    @Published var x: CGFloat = 0
    @Published var y: CGFloat = 0
    private let manager = CMMotionManager()

    func start() {
        guard manager.isDeviceMotionAvailable else { return }
        manager.deviceMotionUpdateInterval = 1 / 30
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self = self, let m = motion else { return }
            withAnimation(.easeOut(duration: 0.15)) {
                self.x = CGFloat(m.attitude.roll) * 30
                self.y = CGFloat(m.attitude.pitch) * 30
            }
        }
    }

    func stop() {
        manager.stopDeviceMotionUpdates()
        x = 0; y = 0
    }
}

// MARK: - O4 Context (long-press gesture)

private struct O4Context: View {
    @ObservedObject var data: OnboardData
    @State private var locked = false
    @State private var pressProgress: CGFloat = 0

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 22) {
                // Scene: nest separated from flock; long-press to lock the nest
                ZStack {
                    RoundedRectangle(cornerRadius: 30).fill(BF.bgSoft).frame(height: 200)
                    HStack(spacing: 0) {
                        HenNestIllustration(settle: 1, size: 110)
                            .frame(maxWidth: .infinity)
                        if data.separateNest {
                            Rectangle().fill(BF.border).frame(width: 4).padding(.vertical, 30)
                        }
                        VStack(spacing: 6) {
                            ChickView(size: 40)
                            ChickView(size: 40)
                        }
                        .frame(maxWidth: .infinity)
                        .opacity(data.separateNest ? 0.5 : 1)
                    }
                    .padding(.horizontal, 20)

                    if locked {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 30)).foregroundColor(BF.live)
                            .padding(12).background(Circle().fill(BF.card))
                            .transition(.scale)
                    }
                }

                Text(locked ? "Nest locked & safe ✅" : "Long-press the scene to lock the nest 🔒")
                    .font(.bfCaption(13)).foregroundColor(locked ? BF.live : BF.textMuted)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Nest & Context").font(.bfTitle()).foregroundColor(BF.textPrimary)
                    Text("Describe the nest setup and reminders. Separate nests protect the clutch.")
                        .font(.bfBody()).foregroundColor(BF.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                BFCard {
                    VStack(spacing: 14) {
                        BFField(title: "Workspace name", placeholder: "Backyard Coop",
                                text: $data.workspace, icon: "house.fill")
                        BFToggleRow(title: "Separate nest from flock", icon: "lock.shield.fill",
                                    isOn: $data.separateNest)
                    }
                }
            }
            .padding(20)
            .contentShape(Rectangle())
            .onLongPressGesture(minimumDuration: 0.5) {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { locked.toggle() }
            }
        }
    }
}

// MARK: - O5 First (double-tap gesture)

private struct O5First: View {
    @ObservedObject var data: OnboardData
    @State private var pop = false

    private let choices = ["Create Now", "Use Sample", "Start Empty"]
    private let icons = ["plus.circle.fill", "sparkles", "tray.fill"]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 22) {
                ZStack {
                    Circle().fill(BF.live.opacity(0.10)).frame(width: 190, height: 190)
                        .scaleEffect(pop ? 1.1 : 1)
                    if data.firstChoice == "Use Sample" {
                        ZStack {
                            DayArcView(total: 21, current: 14, milestones: [7, 14, 18])
                                .frame(width: 160, height: 160)
                            HenNestIllustration(settle: 1, size: 110)
                        }
                    } else {
                        HenNestIllustration(settle: 1, size: 150)
                            .scaleEffect(pop ? 1.06 : 1)
                    }
                }
                .frame(height: 200)
                .onTapGesture(count: 2) {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) { pop = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                        withAnimation { pop = false }
                    }
                }

                Text("Double-tap to preview ✨")
                    .font(.bfCaption(13)).foregroundColor(BF.textMuted)

                VStack(alignment: .leading, spacing: 6) {
                    Text("First Clutch Record").font(.bfTitle()).foregroundColor(BF.textPrimary)
                    Text("Create one clutch now, load a sample, or start empty.")
                        .font(.bfBody()).foregroundColor(BF.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                BFCard {
                    VStack(spacing: 12) {
                        BFField(title: "Clutch title", placeholder: "Spring Clutch",
                                text: $data.clutchTitle, icon: "square.and.pencil")
                        HStack(spacing: 10) {
                            ForEach(Array(choices.enumerated()), id: \.offset) { idx, c in
                                let sel = data.firstChoice == c
                                VStack(spacing: 8) {
                                    Image(systemName: icons[idx])
                                        .font(.system(size: 22))
                                        .foregroundColor(sel ? BF.live : BF.textMuted)
                                    Text(c).font(.bfCaption(12))
                                        .foregroundColor(sel ? BF.textPrimary : BF.textSecondary)
                                        .multilineTextAlignment(.center)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(RoundedRectangle(cornerRadius: 14).fill(sel ? BF.live.opacity(0.1) : BF.bgSoft))
                                .overlay(RoundedRectangle(cornerRadius: 14).stroke(sel ? BF.live : BF.border, lineWidth: sel ? 2 : 1))
                                .onTapGesture {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { data.firstChoice = c }
                                }
                            }
                        }
                    }
                }
            }
            .padding(20)
        }
    }
}
