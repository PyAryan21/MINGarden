// MindGarden — EcosystemViewModel.swift
// Central ViewModel bridging logic engines to platform-specific views

import Foundation
import Combine
import SwiftUI

@MainActor
public final class EcosystemViewModel: ObservableObject {
    // MARK: - Published State

    @Published public var state: EcosystemState
    @Published public var selectedMood: MoodState = .neutral
    @Published public var moodIntensity: Double = 0.5
    @Published public var pendingAnimations: [GardenAnimation] = []
    @Published public var insights: [GardenInsight] = []
    @Published public var isInFocusSession: Bool = false
    @Published public var focusProgress: Double = 0.0
    @Published public var focusSecondsRemaining: Int = 0
    @Published public var weatherState: WeatherState = WeatherState()
    @Published public var showingInsightPanel: Bool = false
    @Published public var showingPlantPicker: Bool = false
    @Published public var activeToast: ToastMessage? = nil
    @Published public var isDraggingMoodIntensity: Bool = false
    @Published public var parallaxOffset: CGSize = .zero  // macOS mouse

    // MARK: - Engines

    private let gardenLogic: GardenLogic
    private let insightEngine: InsightEngine
    private let persistence: PersistenceService

    // MARK: - Focus Timer

    private var focusTimerPublisher: AnyCancellable?
    private var focusStartTime: Date?
    private var focusTargetDuration: TimeInterval = 0

    // MARK: - Combine

    private var cancellables = Set<AnyCancellable>()

    // MARK: - Init

    public init() {
        let p = PersistenceService.shared
        let logic = GardenLogic(persistence: p)
        let insight = InsightEngine(persistence: p)

        self.persistence = p
        self.gardenLogic = logic
        self.insightEngine = insight
        self.state = logic.state
        self.weatherState = logic.state.weatherParticles

        bindLogicEngine()
        loadInsights()
        runInsightAnalysis()
    }

    // MARK: - Bindings

    private func bindLogicEngine() {
        gardenLogic.$state
            .receive(on: RunLoop.main)
            .sink { [weak self] newState in
                self?.state = newState
                self?.weatherState = newState.weatherParticles
            }
            .store(in: &cancellables)

        gardenLogic.$pendingAnimations
            .receive(on: RunLoop.main)
            .assign(to: &$pendingAnimations)
    }

    private func loadInsights() {
        insights = persistence.loadInsights()
    }

    private func runInsightAnalysis() {
        Task.detached(priority: .background) { [weak self] in
            guard let self else { return }
            let newInsights = self.insightEngine.analyze()
            await MainActor.run {
                for insight in newInsights {
                    self.gardenLogic.addInsight(insight)
                }
                self.insights = self.persistence.loadInsights()
            }
        }
    }

    // MARK: - Mood Actions

    public func commitMoodSelection() {
        gardenLogic.updateMood(selectedMood, intensity: moodIntensity)
        showToast(message: "Garden updated • \(selectedMood.displayName)", icon: "leaf.fill")
        runInsightAnalysis()
    }

    public func updateMoodFromWatch(mood: MoodState, intensity: Double) {
        gardenLogic.updateMood(mood, intensity: intensity, source: .watch)
        selectedMood = mood
        moodIntensity = intensity
    }

    public func processHeartRate(_ bpm: Double) {
        gardenLogic.processHeartRateUpdate(bpm)
        if bpm > 110 {
            showToast(message: "Heart rate spike detected", icon: "heart.fill")
        }
    }

    // MARK: - Focus Session

    public func startFocusSession(minutes: Int) {
        let duration = TimeInterval(minutes * 60)
        focusTargetDuration = duration
        focusStartTime = Date()
        focusSecondsRemaining = minutes * 60
        isInFocusSession = true
        gardenLogic.startFocusSession(duration: duration)
        startFocusTimer()
        showToast(message: "Focus session started • \(minutes) min", icon: "timer")
    }

    public func endFocusSession(moodAfter: MoodState) {
        stopFocusTimer()
        isInFocusSession = false
        focusProgress = 0.0
        gardenLogic.endFocusSession(moodAfter: moodAfter)
        showToast(message: "Session complete • Garden nourished", icon: "checkmark.circle.fill")
        runInsightAnalysis()
    }

    public func recordInterruption() {
        gardenLogic.recordInterruption()
    }

    private func startFocusTimer() {
        focusTimerPublisher = Timer
            .publish(every: 1.0, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.tickFocusTimer()
            }
    }

    private func stopFocusTimer() {
        focusTimerPublisher?.cancel()
        focusTimerPublisher = nil
    }

    private func tickFocusTimer() {
        guard let start = focusStartTime else { return }
        let elapsed = Date().timeIntervalSince(start)
        focusProgress = min(1.0, elapsed / focusTargetDuration)
        let remaining = max(0, Int(focusTargetDuration - elapsed))
        focusSecondsRemaining = remaining
        if remaining == 0 { endFocusSession(moodAfter: selectedMood) }
    }

    // MARK: - Plant Management

    public func plantSeed(species: PlantSpecies, at position: PlantPosition) {
        gardenLogic.plantSeed(species: species, at: position)
        showToast(message: "\(species.displayName) planted", icon: "leaf")
    }

    // MARK: - Insight Management

    public func markInsightRead(_ insight: GardenInsight) {
        if let idx = insights.firstIndex(where: { $0.id == insight.id }) {
            insights[idx].isRead = true
        }
        persistence.saveInsights(insights)
    }

    public var unreadInsightCount: Int {
        insights.filter { !$0.isRead }.count
    }

    // MARK: - Toast

    public func showToast(message: String, icon: String) {
        activeToast = ToastMessage(message: message, icon: icon)
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in
            withAnimation(.easeOut(duration: 0.3)) {
                self?.activeToast = nil
            }
        }
    }

    // MARK: - macOS Parallax

    public func updateParallax(offset: CGSize) {
        withAnimation(.easeOut(duration: 0.1)) {
            parallaxOffset = offset
        }
    }

    // MARK: - Computed Properties

    public var balancePercentage: Int { Int(state.balanceIndex * 100) }

    public var formattedFocusTime: String {
        let m = focusSecondsRemaining / 60
        let s = focusSecondsRemaining % 60
        return String(format: "%02d:%02d", m, s)
    }

    public var gardenHealthSummary: String {
        let health = state.activePlants.map(\.health).reduce(0, +) / Double(max(state.activePlants.count, 1))
        switch health {
        case 0.9...: return "Thriving"
        case 0.7...: return "Healthy"
        case 0.5...: return "Recovering"
        case 0.3...: return "Struggling"
        default:     return "Weathered"
        }
    }

    public var skyGradientColors: [Color] {
        let intensity = state.weatherParticles.rainIntensity
        let cloud = state.weatherParticles.cloudCoverage
        if intensity > 0.7 {
            return [Color(hex: "#1a1a2e"), Color(hex: "#2d3561")]
        } else if cloud > 0.5 {
            return [Color(hex: "#6b7a8d"), Color(hex: "#a8b4c0")]
        } else if state.mood == .joyful || state.mood == .serene {
            return [Color(hex: "#87CEEB"), Color(hex: "#E0F4FF")]
        } else {
            return [Color(hex: "#5B9BD5"), Color(hex: "#C8E6FF")]
        }
    }
}

// MARK: - Toast Message Model

public struct ToastMessage: Identifiable {
    public let id = UUID()
    public let message: String
    public let icon: String
}

// MARK: - Color Hex Extension

public extension Color {
    init(hex: String) {
        let scanner = Scanner(string: hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted))
        var rgbValue: UInt64 = 0
        scanner.scanHexInt64(&rgbValue)
        let r = Double((rgbValue & 0xff0000) >> 16) / 255
        let g = Double((rgbValue & 0x00ff00) >> 8) / 255
        let b = Double(rgbValue & 0x0000ff) / 255
        self.init(red: r, green: g, blue: b)
    }
}
