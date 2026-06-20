//
//  LaunchView.swift
//  BroodyFlow
//
//  Thematic splash: a hen settles onto a clutch while a 21-tick day arc
//  fills around the nest, first tick glowing amber.
//  Three simultaneous layers: gradient shift, hen+arc, logo entrance.
//  All loops stopped cleanly on disappear via a single coordinator timer.
//

import SwiftUI

struct LaunchView: View {
    var onFinish: () -> Void

    @State private var isVisible = false
    // Layer 1 — background
    @State private var bgShift: CGFloat = 0
    @State private var glowPulse: CGFloat = 0
    // Layer 2 — hen + arc
    @State private var henSettle: CGFloat = 0
    @State private var arcFill: CGFloat = 0
    @State private var henDrop: CGFloat = -120
    // Layer 3 — logo
    @State private var showLogo = false
    // Exit
    @State private var exitScale: CGFloat = 1
    @State private var exitOpacity: CGFloat = 1

    @State private var timer: Timer?

    var body: some View {
        ZStack {
            // Layer 1: shifting warm gradient
            LinearGradient(
                colors: [BF.bg, BF.bgSoft, Color(hex: "#F6E4BF")],
                startPoint: UnitPoint(x: 0.5 - 0.4 * bgShift, y: 0),
                endPoint: UnitPoint(x: 0.5 + 0.4 * bgShift, y: 1)
            )
            .ignoresSafeArea()

            // Soft amber glow behind the nest
            Circle()
                .fill(BF.primary.opacity(0.18))
                .frame(width: 260, height: 260)
                .scaleEffect(1 + glowPulse * 0.12)
                .blur(radius: 40)
                .offset(y: 20)

            VStack(spacing: 28) {
                Spacer()

                // Layer 2: hen settling onto nest, arc filling
                ZStack {
                    SplashArc(total: 21, fill: arcFill)
                        .frame(width: 250, height: 250)
                    HenNestIllustration(settle: henSettle, showEggs: true, size: 150)
                        .offset(y: henDrop)
                }
                .frame(width: 260, height: 260)

                // Layer 3: logo + title entrance
                VStack(spacing: 8) {
                    Text("Broody Flow")
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .foregroundColor(BF.textPrimary)
                    Text("Let the hen do the hatching.")
                        .font(.bfBody(15))
                        .foregroundColor(BF.textSecondary)
                }
                .opacity(showLogo ? 1 : 0)
                .scaleEffect(showLogo ? 1 : 0.8)
                .offset(y: showLogo ? 0 : 16)

                Spacer()
            }
            .padding()
        }
        .scaleEffect(exitScale)
        .opacity(Double(exitOpacity))
        .onAppear(perform: start)
        .onDisappear(perform: stop)
    }

    private func start() {
        isVisible = true

        // Layer 1 loops
        withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) {
            bgShift = 1
        }
        withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
            glowPulse = 1
        }

        // Layer 2: hen drops and settles
        withAnimation(.spring(response: 0.9, dampingFraction: 0.6).delay(0.2)) {
            henDrop = 6
            henSettle = 1
        }
        // Arc fills around the nest
        withAnimation(.easeInOut(duration: 1.5).delay(0.55)) {
            arcFill = 1
        }

        // Layer 3: logo entrance
        withAnimation(.spring(response: 0.6, dampingFraction: 0.7).delay(1.5)) {
            showLogo = true
        }

        // Single coordinator timer drives the exit at 2.6s
        timer = Timer.scheduledTimer(withTimeInterval: 2.6, repeats: false) { _ in
            guard isVisible else { return }
            withAnimation(.easeIn(duration: 0.4)) {
                exitScale = 1.35
                exitOpacity = 0
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.38) {
                onFinish()
            }
        }
    }

    private func stop() {
        isVisible = false
        timer?.invalidate()
        timer = nil
        // Reset loop state so repeating animations don't leak into the main app.
        bgShift = 0
        glowPulse = 0
    }
}

// MARK: - Splash arc (fraction-based, first tick glows)

private struct SplashArc: View {
    var total: Int
    var fill: CGFloat   // 0...1

    private let startAngle: Double = 130
    private let sweep: Double = 280

    var body: some View {
        GeometryReader { geo in
            let r = min(geo.size.width, geo.size.height) / 2 - 8
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            let lit = Int(fill * CGFloat(total))
            ZStack {
                ForEach(0..<total, id: \.self) { i in
                    let angle = startAngle + sweep * Double(i) / Double(total - 1)
                    let rad = angle * .pi / 180
                    let isLit = i <= lit
                    Circle()
                        .fill(i == 0 && isLit ? BF.action : (isLit ? BF.primary : BF.border))
                        .frame(width: i == 0 ? 14 : 9, height: i == 0 ? 14 : 9)
                        .position(x: center.x + r * cos(rad), y: center.y + r * sin(rad))
                        .shadow(color: isLit ? BF.amberGlow : .clear, radius: 5)
                }
            }
        }
    }
}
