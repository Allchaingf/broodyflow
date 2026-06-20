//
//  Theme.swift
//  BroodyFlow
//
//  Design system: warm beige / amber farm palette.
//  All colors are dynamic so light/dark theme switching is visible instantly.
//

import SwiftUI

// MARK: - Hex helper

extension Color {
    init(hex: String) {
        let s = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: s).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch s.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        }
        self.init(.sRGB,
                  red: Double(r) / 255,
                  green: Double(g) / 255,
                  blue: Double(b) / 255,
                  opacity: Double(a) / 255)
    }
}

private func dyn(light: String, dark: String) -> Color {
    Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(Color(hex: dark))
            : UIColor(Color(hex: light))
    })
}

// MARK: - Palette

enum BF {
    // Backgrounds
    static let bg        = dyn(light: "#FBF4E6", dark: "#16110A")
    static let bgSoft    = dyn(light: "#F3E8D2", dark: "#1E1710")
    static let bgDeep    = dyn(light: "#EBDCC0", dark: "#0F0B05")

    // Cards
    static let card      = dyn(light: "#FFFFFF", dark: "#241B0E")
    static let cardHover = dyn(light: "#FBF4E6", dark: "#2C2113")
    static let border    = dyn(light: "#E8D9BD", dark: "#3A2C16")
    static let divider   = dyn(light: "#EFE2C7", dark: "#332815")

    // Primary amber
    static let primary       = dyn(light: "#E0982A", dark: "#E0982A")
    static let primaryActive  = dyn(light: "#C27D18", dark: "#F4BE5A")
    static let primaryGlow    = dyn(light: "#F4BE5A", dark: "#F4BE5A")

    // Action orange
    static let action     = dyn(light: "#EE8A3A", dark: "#EE8A3A")
    static let actionGlow = dyn(light: "#F8AE66", dark: "#F8AE66")

    // Live egg green
    static let live     = dyn(light: "#5FA84A", dark: "#88C77A")
    static let liveGlow = dyn(light: "#88C77A", dark: "#88C77A")

    // Alert red
    static let danger   = dyn(light: "#E5484D", dark: "#FF6B6F")

    // Status
    static let statusOK      = dyn(light: "#5FA84A", dark: "#88C77A")
    static let statusWork    = dyn(light: "#E0982A", dark: "#F4BE5A")
    static let statusAttn    = dyn(light: "#F5B400", dark: "#FFCB3D")
    static let statusLoss    = dyn(light: "#E5484D", dark: "#FF6B6F")

    // Text
    static let textPrimary   = dyn(light: "#3A2C12", dark: "#F4EBDA")
    static let textSecondary = dyn(light: "#6E5A2C", dark: "#C8B58A")
    static let textMuted     = dyn(light: "#A89464", dark: "#8A7A52")

    // Button text on colored fills
    static let onPrimary = Color(hex: "#3A2806")
    static let onAction  = Color(hex: "#3A1F08")
    static let onLive    = Color.white
    static let onDanger  = Color.white

    // Gradients
    static var primaryGradient: LinearGradient {
        LinearGradient(colors: [primary, action],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var warmGradient: LinearGradient {
        LinearGradient(colors: [Color(hex: "#F4BE5A"), Color(hex: "#EE8A3A")],
                       startPoint: .top, endPoint: .bottom)
    }
    static var bgGradient: LinearGradient {
        LinearGradient(colors: [bg, bgSoft], startPoint: .top, endPoint: .bottom)
    }

    // Effects
    static let amberGlow = Color(hex: "#E0982A").opacity(0.22)
    static let warmGlow  = Color(hex: "#EE8A3A").opacity(0.20)
    static let shadow    = Color(hex: "#785A1E").opacity(0.12)
}

// MARK: - Theme preference

enum AppTheme: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var label: String {
        switch self {
        case .system: return "System"
        case .light:  return "Light"
        case .dark:   return "Dark"
        }
    }
    var icon: String {
        switch self {
        case .system: return "circle.lefthalf.fill"
        case .light:  return "sun.max.fill"
        case .dark:   return "moon.fill"
        }
    }
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light:  return .light
        case .dark:   return .dark
        }
    }
}

// MARK: - Typography

extension Font {
    static func bfTitle(_ size: CGFloat = 26) -> Font { .system(size: size, weight: .bold, design: .rounded) }
    static func bfHeadline(_ size: CGFloat = 18) -> Font { .system(size: size, weight: .semibold, design: .rounded) }
    static func bfBody(_ size: CGFloat = 15) -> Font { .system(size: size, weight: .regular, design: .rounded) }
    static func bfCaption(_ size: CGFloat = 12) -> Font { .system(size: size, weight: .medium, design: .rounded) }
}
