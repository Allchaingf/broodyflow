//
//  Components.swift
//  BroodyFlow
//
//  Reusable component library + custom farm illustrations.
//  All icons here are SF Symbols that exist on iOS 14.0.
//

import SwiftUI

// MARK: - Custom shapes

/// A classic egg silhouette (narrower top, rounder bottom).
struct EggShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        let cx = rect.midX
        p.move(to: CGPoint(x: cx, y: rect.minY))
        p.addCurve(to: CGPoint(x: rect.maxX, y: rect.minY + h * 0.62),
                   control1: CGPoint(x: cx + w * 0.32, y: rect.minY),
                   control2: CGPoint(x: rect.maxX, y: rect.minY + h * 0.28))
        p.addCurve(to: CGPoint(x: cx, y: rect.maxY),
                   control1: CGPoint(x: rect.maxX, y: rect.minY + h * 0.88),
                   control2: CGPoint(x: cx + w * 0.32, y: rect.maxY))
        p.addCurve(to: CGPoint(x: rect.minX, y: rect.minY + h * 0.62),
                   control1: CGPoint(x: cx - w * 0.32, y: rect.maxY),
                   control2: CGPoint(x: rect.minX, y: rect.minY + h * 0.88))
        p.addCurve(to: CGPoint(x: cx, y: rect.minY),
                   control1: CGPoint(x: rect.minX, y: rect.minY + h * 0.28),
                   control2: CGPoint(x: cx - w * 0.32, y: rect.minY))
        p.closeSubpath()
        return p
    }
}

/// A soft nest (half-ellipse bowl made of straw strokes is faked with arcs).
struct NestShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.addEllipse(in: rect)
        return p
    }
}

// MARK: - Egg icon view (candling look)

struct EggBadge: View {
    var status: EggStatus
    var number: Int? = nil
    var size: CGFloat = 44

    var body: some View {
        ZStack {
            EggShape()
                .fill(LinearGradient(colors: [status.color.opacity(0.85), status.color],
                                     startPoint: .top, endPoint: .bottom))
            EggShape()
                .stroke(Color.white.opacity(0.5), lineWidth: 1)
            if let n = number {
                Text("\(n)")
                    .font(.system(size: size * 0.34, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
            }
        }
        .frame(width: size * 0.78, height: size)
        .shadow(color: status.color.opacity(0.35), radius: 4, x: 0, y: 2)
    }
}

// MARK: - Hen on nest illustration

struct HenNestIllustration: View {
    /// 0 = just landing, 1 = fully settled / puffed.
    var settle: CGFloat = 1
    var showEggs: Bool = true
    var size: CGFloat = 160

    var body: some View {
        ZStack {
            // Nest bowl
            Ellipse()
                .fill(LinearGradient(colors: [BF.bgDeep, Color(hex: "#D8C49A")],
                                     startPoint: .top, endPoint: .bottom))
                .frame(width: size, height: size * 0.42)
                .offset(y: size * 0.30)
                .overlay(
                    Ellipse()
                        .stroke(Color(hex: "#C9A86A"), lineWidth: 2)
                        .frame(width: size, height: size * 0.42)
                        .offset(y: size * 0.30)
                )

            if showEggs {
                HStack(spacing: -size * 0.03) {
                    ForEach(0..<3) { _ in
                        EggShape()
                            .fill(Color(hex: "#FFF6E2"))
                            .frame(width: size * 0.12, height: size * 0.16)
                            .overlay(EggShape().stroke(Color(hex: "#E5D2A8"), lineWidth: 1))
                    }
                }
                .offset(y: size * 0.34)
                .opacity(Double(1 - settle * 0.7))
            }

            // Hen body
            ZStack {
                // Tail
                Capsule()
                    .fill(BF.primaryActive)
                    .frame(width: size * 0.28, height: size * 0.14)
                    .rotationEffect(.degrees(-28))
                    .offset(x: -size * 0.30, y: -size * 0.04)

                // Body (puffs wider as she settles)
                Ellipse()
                    .fill(BF.primaryGradient)
                    .frame(width: size * (0.62 + 0.10 * settle),
                           height: size * (0.46 + 0.04 * settle))

                // Wing
                Ellipse()
                    .fill(BF.primaryActive.opacity(0.55))
                    .frame(width: size * 0.34, height: size * 0.26)
                    .offset(x: size * 0.02, y: size * 0.03)

                // Head
                Circle()
                    .fill(BF.primary)
                    .frame(width: size * 0.26, height: size * 0.26)
                    .offset(x: size * 0.26, y: -size * 0.16)

                // Comb (three little bumps)
                HStack(spacing: -size * 0.012) {
                    ForEach(0..<3) { _ in
                        Circle().fill(BF.danger)
                            .frame(width: size * 0.06, height: size * 0.06)
                    }
                }
                .offset(x: size * 0.26, y: -size * 0.30)

                // Beak
                Triangle()
                    .fill(BF.action)
                    .frame(width: size * 0.09, height: size * 0.07)
                    .rotationEffect(.degrees(90))
                    .offset(x: size * 0.40, y: -size * 0.15)

                // Wattle
                Circle().fill(BF.danger)
                    .frame(width: size * 0.05, height: size * 0.05)
                    .offset(x: size * 0.33, y: -size * 0.07)

                // Eye
                Circle().fill(BF.textPrimary)
                    .frame(width: size * 0.045, height: size * 0.045)
                    .offset(x: size * 0.30, y: -size * 0.18)
            }
            .offset(y: -size * 0.06 + size * 0.05 * settle)
        }
        .frame(width: size, height: size)
    }
}

struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

// MARK: - Chick illustration

struct ChickView: View {
    var size: CGFloat = 60
    var body: some View {
        ZStack {
            // Body
            Circle()
                .fill(LinearGradient(colors: [Color(hex: "#FFD86B"), Color(hex: "#F4BE5A")],
                                     startPoint: .top, endPoint: .bottom))
                .frame(width: size * 0.8, height: size * 0.8)
                .offset(y: size * 0.08)
            // Head
            Circle()
                .fill(Color(hex: "#FFE08A"))
                .frame(width: size * 0.5, height: size * 0.5)
                .offset(y: -size * 0.18)
            // Beak
            Triangle()
                .fill(BF.action)
                .frame(width: size * 0.14, height: size * 0.11)
                .rotationEffect(.degrees(90))
                .offset(x: size * 0.22, y: -size * 0.16)
            // Eye
            Circle().fill(BF.textPrimary)
                .frame(width: size * 0.07, height: size * 0.07)
                .offset(x: size * 0.08, y: -size * 0.22)
            // Feet
            HStack(spacing: size * 0.12) {
                Triangle().fill(BF.action).frame(width: size * 0.1, height: size * 0.1)
                Triangle().fill(BF.action).frame(width: size * 0.1, height: size * 0.1)
            }
            .offset(y: size * 0.46)
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Day arc

/// Circular arc of `total` ticks, `current` filled. Milestones glow.
struct DayArcView: View {
    var total: Int
    var current: Int
    var milestones: [Int] = []
    var lineWidth: CGFloat = 10

    private let startAngle: Double = 135
    private let sweep: Double = 270

    var body: some View {
        GeometryReader { geo in
            let r = min(geo.size.width, geo.size.height) / 2 - lineWidth
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            ZStack {
                ForEach(0..<max(total, 1), id: \.self) { i in
                    let angle = startAngle + sweep * Double(i) / Double(max(total - 1, 1))
                    let rad = angle * .pi / 180
                    let isFilled = i <= current
                    let isMilestone = milestones.contains(i)
                    Circle()
                        .fill(tickColor(filled: isFilled, milestone: isMilestone))
                        .frame(width: isMilestone ? lineWidth * 1.5 : lineWidth,
                               height: isMilestone ? lineWidth * 1.5 : lineWidth)
                        .position(x: center.x + r * cos(rad),
                                  y: center.y + r * sin(rad))
                        .shadow(color: isFilled ? BF.amberGlow : .clear, radius: 4)
                }
                VStack(spacing: 2) {
                    Text("\(current)")
                        .font(.system(size: r * 0.5, weight: .bold, design: .rounded))
                        .foregroundColor(BF.primary)
                    Text("of \(total) days")
                        .font(.bfCaption())
                        .foregroundColor(BF.textSecondary)
                }
            }
        }
    }

    private func tickColor(filled: Bool, milestone: Bool) -> Color {
        if milestone { return filled ? BF.action : BF.action.opacity(0.4) }
        return filled ? BF.primary : BF.border
    }
}

// MARK: - Buttons

struct BFButtonStyle: ButtonStyle {
    var bg: Color
    var fg: Color
    var filled: Bool = true
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.bfHeadline(16))
            .foregroundColor(fg)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(filled ? bg : Color.clear)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(bg, lineWidth: filled ? 0 : 1.5)
                    )
            )
            .shadow(color: filled ? bg.opacity(0.30) : .clear, radius: 8, x: 0, y: 4)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

enum BFButtonKind { case primary, action, live, danger, ghost }

struct BFButton: View {
    var title: String
    var icon: String? = nil
    var kind: BFButtonKind = .primary
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon = icon { Image(systemName: icon) }
                Text(title)
            }
        }
        .buttonStyle(style)
    }

    private var style: BFButtonStyle {
        switch kind {
        case .primary: return BFButtonStyle(bg: BF.primary, fg: BF.onPrimary)
        case .action:  return BFButtonStyle(bg: BF.action, fg: BF.onAction)
        case .live:    return BFButtonStyle(bg: BF.live, fg: BF.onLive)
        case .danger:  return BFButtonStyle(bg: BF.danger, fg: BF.onDanger)
        case .ghost:   return BFButtonStyle(bg: BF.primary, fg: BF.primary, filled: false)
        }
    }
}

// MARK: - Cards

struct BFCard<Content: View>: View {
    var padding: CGFloat = 16
    @ViewBuilder var content: () -> Content
    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(BF.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(BF.border, lineWidth: 1)
            )
            .shadow(color: BF.shadow, radius: 10, x: 0, y: 6)
    }
}

// MARK: - Section header

struct SectionHeader: View {
    var title: String
    var icon: String? = nil
    var body: some View {
        HStack(spacing: 8) {
            if let icon = icon {
                Image(systemName: icon).foregroundColor(BF.primary)
            }
            Text(title)
                .font(.bfHeadline(17))
                .foregroundColor(BF.textPrimary)
            Spacer()
        }
    }
}

// MARK: - Screen header (title + subtitle)

struct ScreenHeader: View {
    var title: String
    var subtitle: String
    var icon: String? = nil
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                if let icon = icon {
                    ZStack {
                        Circle().fill(BF.primary.opacity(0.15)).frame(width: 38, height: 38)
                        Image(systemName: icon).foregroundColor(BF.primary)
                    }
                }
                Text(title)
                    .font(.bfTitle(24))
                    .foregroundColor(BF.textPrimary)
            }
            Text(subtitle)
                .font(.bfBody())
                .foregroundColor(BF.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Text field & editor

struct BFField: View {
    var title: String
    var placeholder: String
    @Binding var text: String
    var icon: String? = nil
    var keyboard: UIKeyboardType = .default

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.bfCaption()).foregroundColor(BF.textSecondary)
            HStack(spacing: 8) {
                if let icon = icon {
                    Image(systemName: icon).foregroundColor(BF.textMuted)
                }
                TextField(placeholder, text: $text)
                    .keyboardType(keyboard)
                    .font(.bfBody())
                    .foregroundColor(BF.textPrimary)
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 12).fill(BF.bgSoft))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(BF.border, lineWidth: 1))
        }
    }
}

struct BFEditor: View {
    var title: String
    @Binding var text: String
    var height: CGFloat = 90

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.bfCaption()).foregroundColor(BF.textSecondary)
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 12).fill(BF.bgSoft)
                RoundedRectangle(cornerRadius: 12).stroke(BF.border, lineWidth: 1)
                if text.isEmpty {
                    Text("Notes…")
                        .font(.bfBody())
                        .foregroundColor(BF.textMuted)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                }
                TextEditor(text: $text)
                    .font(.bfBody())
                    .foregroundColor(BF.textPrimary)
                    .padding(8)
                    .background(Color.clear)
                    .onAppear { UITextView.appearance().backgroundColor = .clear }
            }
            .frame(height: height)
        }
    }
}

// MARK: - Stepper field

struct BFStepperField: View {
    var title: String
    @Binding var value: Int
    var range: ClosedRange<Int> = 0...99
    var icon: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.bfCaption()).foregroundColor(BF.textSecondary)
            HStack {
                if let icon = icon {
                    Image(systemName: icon).foregroundColor(BF.primary)
                }
                Text("\(value)")
                    .font(.bfHeadline(18))
                    .foregroundColor(BF.textPrimary)
                Spacer()
                HStack(spacing: 14) {
                    roundBtn("minus") {
                        if value > range.lowerBound { value -= 1 }
                    }
                    roundBtn("plus") {
                        if value < range.upperBound { value += 1 }
                    }
                }
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 12).fill(BF.bgSoft))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(BF.border, lineWidth: 1))
        }
    }

    private func roundBtn(_ symbol: String, _ act: @escaping () -> Void) -> some View {
        Button(action: act) {
            Image(systemName: symbol)
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(BF.onPrimary)
                .frame(width: 30, height: 30)
                .background(Circle().fill(BF.primary))
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Selectable chips

struct ChipPicker<T: Hashable>: View {
    var title: String
    var options: [T]
    var label: (T) -> String
    @Binding var selection: T

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.bfCaption()).foregroundColor(BF.textSecondary)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(options, id: \.self) { opt in
                        let isSel = opt == selection
                        Text(label(opt))
                            .font(.bfCaption(13))
                            .fontWeight(isSel ? .bold : .medium)
                            .foregroundColor(isSel ? BF.onPrimary : BF.textSecondary)
                            .padding(.horizontal, 14).padding(.vertical, 9)
                            .background(
                                Capsule().fill(isSel ? BF.primary : BF.bgSoft)
                            )
                            .overlay(Capsule().stroke(BF.border, lineWidth: isSel ? 0 : 1))
                            .onTapGesture {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                    selection = opt
                                }
                            }
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }
}

// MARK: - Toggle row

struct BFToggleRow: View {
    var title: String
    var icon: String
    @Binding var isOn: Bool
    var tint: Color = BF.primary

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(tint.opacity(0.15)).frame(width: 34, height: 34)
                Image(systemName: icon).foregroundColor(tint).font(.system(size: 15))
            }
            Text(title).font(.bfBody(15)).foregroundColor(BF.textPrimary)
            Spacer()
            Toggle("", isOn: $isOn).labelsHidden().toggleStyle(SwitchToggleStyle(tint: tint))
        }
    }
}

// MARK: - Stat pill

struct StatPill: View {
    var value: String
    var label: String
    var icon: String
    var color: Color = BF.primary

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon).foregroundColor(color).font(.system(size: 18))
            Text(value).font(.bfHeadline(18)).foregroundColor(BF.textPrimary)
            Text(label).font(.bfCaption(11)).foregroundColor(BF.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(RoundedRectangle(cornerRadius: 16).fill(BF.card))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(BF.border, lineWidth: 1))
    }
}

// MARK: - Confidence meter

struct ConfidenceMeter: View {
    var value: Double      // 0...1
    var label: String
    var color: Color = BF.live

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(label).font(.bfCaption()).foregroundColor(BF.textSecondary)
                Spacer()
                Text("\(Int(value * 100))%").font(.bfCaption()).foregroundColor(color)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(BF.bgDeep).frame(height: 10)
                    Capsule().fill(color)
                        .frame(width: max(10, geo.size.width * CGFloat(value)), height: 10)
                        .animation(.spring(response: 0.4, dampingFraction: 0.7), value: value)
                }
            }
            .frame(height: 10)
        }
    }
}

// MARK: - Status badge

struct StatusBadge: View {
    var status: ClutchStatus
    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: status.icon).font(.system(size: 11, weight: .bold))
            Text(status.label).font(.bfCaption(12))
        }
        .foregroundColor(.white)
        .padding(.horizontal, 10).padding(.vertical, 5)
        .background(Capsule().fill(status.color))
    }
}

// MARK: - Empty state

struct EmptyStateCard: View {
    var icon: String
    var title: String
    var message: String
    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle().fill(BF.primary.opacity(0.12)).frame(width: 70, height: 70)
                Image(systemName: icon).font(.system(size: 28)).foregroundColor(BF.primary)
            }
            Text(title).font(.bfHeadline()).foregroundColor(BF.textPrimary)
            Text(message).font(.bfBody(14)).foregroundColor(BF.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(28)
        .background(RoundedRectangle(cornerRadius: 20).fill(BF.card))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(BF.border, lineWidth: 1))
    }
}

// MARK: - Toast

struct ToastView: View {
    var text: String
    var icon: String = "checkmark.circle.fill"
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon).foregroundColor(.white)
            Text(text).font(.bfCaption(14)).foregroundColor(.white)
        }
        .padding(.horizontal, 18).padding(.vertical, 12)
        .background(Capsule().fill(BF.live))
        .shadow(color: BF.live.opacity(0.4), radius: 10, y: 4)
    }
}

/// Attach a transient confirmation toast.
struct ToastModifier: ViewModifier {
    @Binding var message: String?
    func body(content: Content) -> some View {
        ZStack {
            content
            if let msg = message {
                VStack {
                    Spacer()
                    ToastView(text: msg)
                        .padding(.bottom, 30)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                .onAppear {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                        withAnimation { message = nil }
                    }
                }
            }
        }
    }
}

extension View {
    func toast(_ message: Binding<String?>) -> some View {
        modifier(ToastModifier(message: message))
    }

    func bfScreenBackground() -> some View {
        self.background(BF.bg.ignoresSafeArea())
    }
}

// MARK: - Date field

struct BFDateField: View {
    var title: String
    @Binding var date: Date
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.bfCaption()).foregroundColor(BF.textSecondary)
            HStack {
                Image(systemName: "calendar").foregroundColor(BF.primary)
                DatePicker("", selection: $date, displayedComponents: .date)
                    .labelsHidden()
                Spacer()
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 12).fill(BF.bgSoft))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(BF.border, lineWidth: 1))
        }
    }
}

// MARK: - Severity rating

struct RatingRow: View {
    var title: String
    @Binding var value: Int
    var max: Int = 5
    var color: Color = BF.primary
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.bfCaption()).foregroundColor(BF.textSecondary)
            HStack(spacing: 8) {
                ForEach(1...max, id: \.self) { i in
                    Image(systemName: i <= value ? "circle.fill" : "circle")
                        .foregroundColor(i <= value ? color : BF.border)
                        .font(.system(size: 20))
                        .onTapGesture {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { value = i }
                        }
                }
            }
        }
    }
}
