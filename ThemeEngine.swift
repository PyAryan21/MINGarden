// MindGarden — ThemeEngine.swift
// Adaptive theming system: light, dark, OLED, and four seasonal palettes.
// All views read from this singleton via @EnvironmentObject.

import SwiftUI
import Combine

// MARK: - Theme Definition

public struct GardenTheme {
    public let name: String
    public let skyTop: Color
    public let skyBottom: Color
    public let groundColor: Color
    public let grassColor: Color
    public let accentColor: Color
    public let cardBackground: Color
    public let textPrimary: Color
    public let textSecondary: Color
    public let particleColor: Color
    public let isDark: Bool

    // MARK: Presets

    public static let daylight = GardenTheme(
        name: "Daylight",
        skyTop:         Color(hex: "#5B9BD5"),
        skyBottom:      Color(hex: "#C8E6FF"),
        groundColor:    Color(hex: "#5C4033"),
        grassColor:     Color(hex: "#4A7856"),
        accentColor:    Color(hex: "#6BCB77"),
        cardBackground: Color(hex: "#FFFFFF").opacity(0.85),
        textPrimary:    Color(hex: "#1A1A2E"),
        textSecondary:  Color(hex: "#6B7280"),
        particleColor:  Color(hex: "#FFFFFF"),
        isDark: false
    )

    public static let midnight = GardenTheme(
        name: "Midnight",
        skyTop:         Color(hex: "#050A18"),
        skyBottom:      Color(hex: "#0F1F3D"),
        groundColor:    Color(hex: "#1A1008"),
        grassColor:     Color(hex: "#1A3020"),
        accentColor:    Color(hex: "#4ECCA3"),
        cardBackground: Color(hex: "#0D1117").opacity(0.9),
        textPrimary:    Color(hex: "#E8F4F8"),
        textSecondary:  Color(hex: "#8899AA"),
        particleColor:  Color(hex: "#AACCFF"),
        isDark: true
    )

    public static let spring = GardenTheme(
        name: "Spring Blossom",
        skyTop:         Color(hex: "#A8D8EA"),
        skyBottom:      Color(hex: "#FFE5EC"),
        groundColor:    Color(hex: "#7B5C3E"),
        grassColor:     Color(hex: "#68B06F"),
        accentColor:    Color(hex: "#FF9FB2"),
        cardBackground: Color(hex: "#FFF0F3").opacity(0.92),
        textPrimary:    Color(hex: "#2D1B22"),
        textSecondary:  Color(hex: "#8B6577"),
        particleColor:  Color(hex: "#FFB7C5"),
        isDark: false
    )

    public static let autumn = GardenTheme(
        name: "Autumn Dusk",
        skyTop:         Color(hex: "#2C1810"),
        skyBottom:      Color(hex: "#C84B11"),
        groundColor:    Color(hex: "#3D2B1F"),
        grassColor:     Color(hex: "#5B4A2E"),
        accentColor:    Color(hex: "#FF8C42"),
        cardBackground: Color(hex: "#1A1008").opacity(0.9),
        textPrimary:    Color(hex: "#F5E6D3"),
        textSecondary:  Color(hex: "#B8967A"),
        particleColor:  Color(hex: "#FFB347"),
        isDark: true
    )

    public static let oled = GardenTheme(
        name: "OLED Black",
        skyTop:         Color(hex: "#000000"),
        skyBottom:      Color(hex: "#0A0A0A"),
        groundColor:    Color(hex: "#050505"),
        grassColor:     Color(hex: "#0A1A0A"),
        accentColor:    Color(hex: "#39FF14"),
        cardBackground: Color(hex: "#000000").opacity(0.95),
        textPrimary:    Color(hex: "#FFFFFF"),
        textSecondary:  Color(hex: "#555555"),
        particleColor:  Color(hex: "#39FF14"),
        isDark: true
    )

    public static let winter = GardenTheme(
        name: "Winter Frost",
        skyTop:         Color(hex: "#C9D6E3"),
        skyBottom:      Color(hex: "#E8EFF7"),
        groundColor:    Color(hex: "#D4E4F0"),
        grassColor:     Color(hex: "#B0C8D8"),
        accentColor:    Color(hex: "#5BA4CF"),
        cardBackground: Color(hex: "#F0F5FA").opacity(0.95),
        textPrimary:    Color(hex: "#1C2B3A"),
        textSecondary:  Color(hex: "#607080"),
        particleColor:  Color(hex: "#FFFFFF"),
        isDark: false
    )

    public static let all: [GardenTheme] = [.daylight, .midnight, .spring, .autumn, .winter, .oled]
}

// MARK: - Theme Engine

public final class ThemeEngine: ObservableObject {
    public static let shared = ThemeEngine()

    @Published public var current: GardenTheme = .daylight
    @Published public var isAutoTheme: Bool = true

    private var cancellables = Set<AnyCancellable>()

    private init() {
        let saved = UserDefaults.standard.string(forKey: "mindgarden_theme") ?? "Daylight"
        isAutoTheme = UserDefaults.standard.bool(forKey: "mindgarden_autotheme")
        current = GardenTheme.all.first { $0.name == saved } ?? .daylight
        if isAutoTheme { applyAutoTheme() }
    }

    public func set(_ theme: GardenTheme) {
        withAnimation(.easeInOut(duration: 0.8)) { current = theme }
        UserDefaults.standard.set(theme.name, forKey: "mindgarden_theme")
        isAutoTheme = false
    }

    public func toggleAuto() {
        isAutoTheme.toggle()
        UserDefaults.standard.set(isAutoTheme, forKey: "mindgarden_autotheme")
        if isAutoTheme { applyAutoTheme() }
    }

    /// Picks theme based on time of day + current season
    public func applyAutoTheme() {
        let hour = Calendar.current.component(.hour, from: Date())
        let month = Calendar.current.component(.month, from: Date())

        let season: GardenTheme
        switch month {
        case 3...5:   season = .spring
        case 6...8:   season = .daylight
        case 9...11:  season = .autumn
        default:      season = .winter
        }

        let theme: GardenTheme
        switch hour {
        case 6...8:   theme = season          // dawn — seasonal
        case 9...17:  theme = .daylight        // daytime — always bright
        case 18...20: theme = .autumn          // dusk — warm tones
        case 21...23: theme = .midnight        // evening — dark
        default:      theme = .oled            // deep night — OLED
        }

        withAnimation(.easeInOut(duration: 1.2)) { current = theme }
    }

    /// Update theme to reflect current ecosystem mood
    public func adaptToMood(_ mood: MoodState) {
        guard !isAutoTheme else { return }
        // Subtle accent shift — not a full theme change
    }
}

// MARK: - Environment Key

struct ThemeKey: EnvironmentKey {
    static var defaultValue: GardenTheme = .daylight
}

extension EnvironmentValues {
    var gardenTheme: GardenTheme {
        get { self[ThemeKey.self] }
        set { self[ThemeKey.self] = newValue }
    }
}
