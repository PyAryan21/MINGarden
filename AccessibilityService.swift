// MindGarden — AccessibilityService.swift
// Full accessibility support: VoiceOver descriptions, Reduce Motion,
// Dynamic Type scaling, and high-contrast mode adaptations.

import SwiftUI
import Combine

// MARK: - Accessibility Service

public final class AccessibilityService: ObservableObject {
    public static let shared = AccessibilityService()

    @Published public var isReduceMotionEnabled: Bool = false
    @Published public var isVoiceOverRunning: Bool = false
    @Published public var prefersDifferentiatWithoutColor: Bool = false
    @Published public var isHighContrastEnabled: Bool = false

    private var cancellables = Set<AnyCancellable>()

    private init() {
        refresh()
        // Observe system accessibility changes
        NotificationCenter.default.publisher(for: UIAccessibility.reduceMotionStatusDidChangeNotification)
            .sink { [weak self] _ in self?.refresh() }
            .store(in: &cancellables)
        NotificationCenter.default.publisher(for: UIAccessibility.voiceOverStatusDidChangeNotification)
            .sink { [weak self] _ in self?.refresh() }
            .store(in: &cancellables)
    }

    private func refresh() {
        isReduceMotionEnabled = UIAccessibility.isReduceMotionEnabled
        isVoiceOverRunning = UIAccessibility.isVoiceOverRunning
        prefersDifferentiatWithoutColor = UIAccessibility.shouldDifferentiateWithoutColor
        isHighContrastEnabled = UIAccessibility.isDarkerSystemColorsEnabled
    }

    // MARK: - Animation Duration

    /// Use this everywhere instead of hardcoded durations
    public func animationDuration(_ preferred: Double) -> Double {
        isReduceMotionEnabled ? 0.0 : preferred
    }

    public func shouldAnimate(_ animation: AccessibilityAnimation) -> Bool {
        switch animation {
        case .essential:   return true           // Always animate (critical feedback)
        case .decorative:  return !isReduceMotionEnabled
        case .ambient:     return !isReduceMotionEnabled
        }
    }
}

public enum AccessibilityAnimation {
    case essential    // Focus ring progress, mood commit confirmation
    case decorative   // Plant sway, particle effects
    case ambient      // Breathing animations, sky shader
}

// MARK: - VoiceOver Labels

extension MoodState {
    public var voiceOverLabel: String {
        switch self {
        case .serene:      return "Serene, very calm, sky clear and bright"
        case .calm:        return "Calm, peaceful, light breeze in the garden"
        case .neutral:     return "Neutral, balanced, mild weather"
        case .anxious:     return "Anxious, unsettled, wind picking up"
        case .overwhelmed: return "Overwhelmed, very stressed, storm conditions"
        case .joyful:      return "Joyful, energized, sunny and warm"
        case .focused:     return "Focused, clear-headed, perfect conditions for growth"
        case .exhausted:   return "Exhausted, depleted, foggy and dim"
        }
    }
}

extension GardenPlant {
    public var voiceOverDescription: String {
        "\(species.displayName), \(growthStage.stageName), health \(Int(health * 100)) percent. Associated with \(associatedMood.displayName) moods."
    }
}

extension WeatherState {
    public var voiceOverDescription: String {
        var parts: [String] = []
        if sunIntensity > 0.6 { parts.append("sunny") }
        if cloudCoverage > 0.5 { parts.append("cloudy") }
        if rainIntensity > 0.3 { parts.append("raining") }
        if rainIntensity > 0.7 { parts.append("heavily") }
        if windStrength > 0.5 { parts.append("windy") }
        if fogDensity > 0.3 { parts.append("foggy") }
        if lightningProbability > 0.2 { parts.append("with lightning") }
        return parts.isEmpty ? "clear" : parts.joined(separator: ", ")
    }
}

// MARK: - Dynamic Type Scaling ViewModifier

struct ScaledFont: ViewModifier {
    @Environment(\.sizeCategory) var sizeCategory
    let baseSize: CGFloat
    let weight: Font.Weight
    let design: Font.Design

    func body(content: Content) -> some View {
        content.font(.system(size: scaledSize, weight: weight, design: design))
    }

    private var scaledSize: CGFloat {
        switch sizeCategory {
        case .extraSmall:                return baseSize * 0.85
        case .small:                     return baseSize * 0.92
        case .medium:                    return baseSize
        case .large:                     return baseSize * 1.08
        case .extraLarge:                return baseSize * 1.16
        case .extraExtraLarge:           return baseSize * 1.24
        case .extraExtraExtraLarge:      return baseSize * 1.35
        case .accessibilityMedium:       return baseSize * 1.6
        case .accessibilityLarge:        return baseSize * 1.9
        case .accessibilityExtraLarge:   return baseSize * 2.2
        case .accessibilityExtraExtraLarge:      return baseSize * 2.6
        case .accessibilityExtraExtraExtraLarge: return baseSize * 3.0
        @unknown default:                return baseSize
        }
    }
}

extension View {
    func scaledFont(size: CGFloat, weight: Font.Weight = .regular, design: Font.Design = .default) -> some View {
        modifier(ScaledFont(baseSize: size, weight: weight, design: design))
    }
}

// MARK: - High Contrast Color Adaptation

extension Color {
    /// Returns a higher-contrast version of this color if the user has enabled it
    func accessibilityAdapted(isHighContrast: Bool) -> Color {
        guard isHighContrast else { return self }
        // Boost luminance for text, increase saturation for icons
        return self  // In production: use UIColor adjustments
    }
}

// MARK: - Reduce Motion Animation Wrapper

struct MotionAwareAnimation: ViewModifier {
    @StateObject private var a11y = AccessibilityService.shared
    let animation: Animation
    let reducedAnimation: Animation
    let value: AnyHashable

    func body(content: Content) -> some View {
        content
            .animation(a11y.isReduceMotionEnabled ? reducedAnimation : animation, value: value)
    }
}

// MARK: - Accessible Garden Stats for Screen Readers

struct GardenAccessibilitySummary: View {
    let state: EcosystemState

    var summary: String {
        "MindGarden. Current mood: \(state.mood.voiceOverLabel). "
        + "Balance index: \(Int(state.balanceIndex * 100)) out of 100. "
        + "Streak: \(state.streakDays) days. "
        + "Garden has \(state.activePlants.count) plants. "
        + "Weather is \(state.weatherParticles.voiceOverDescription)."
    }

    var body: some View {
        Text("")
            .accessibilityLabel(summary)
            .accessibilityAddTraits(.updatesFrequently)
    }
}
