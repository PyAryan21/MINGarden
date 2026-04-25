// MindGarden — GardenLogic.swift
// Core ecosystem simulation engine shared across all platforms

import Foundation
import Combine

// MARK: - Garden Logic Engine

public final class GardenLogic: ObservableObject {
    @Published public var state: EcosystemState
    @Published public var weatherTransition: WeatherTransition = .init()
    @Published public var pendingAnimations: [GardenAnimation] = []

    private let persistence: PersistenceService
    private var cancellables = Set<AnyCancellable>()
    private var growthTimer: AnyCancellable?

    // Target weather (for smooth interpolation)
    private var targetWeather: WeatherState = WeatherState()
    private var weatherTimer: AnyCancellable?

    public init(persistence: PersistenceService = .shared) {
        self.persistence = persistence
        self.state = persistence.loadState()
        startGrowthCycle()
        startWeatherInterpolation()
    }

    // MARK: - Mood Update

    public func updateMood(_ mood: MoodState, intensity: Double, source: LogSource = .phone) {
        let previous = state.mood
        state.mood = mood
        state.moodIntensity = intensity
        state.lastUpdated = Date()

        // Compute new weather target
        targetWeather = WeatherState.from(mood: mood, intensity: intensity)

        // Update stress level
        state.stressLevel = mood.environmentIntensity * intensity

        // Log entry
        let entry = MoodLogEntry(mood: mood, intensity: intensity, source: source)
        persistence.appendMoodEntry(entry)

        // Update balance and streak
        let log = persistence.loadMoodLog()
        let sessions = persistence.loadFocusSessions()
        state.balanceIndex = StreakCalculator.balanceIndex(from: log, sessions: sessions)
        state.streakDays = StreakCalculator.calculateStreak(from: log)

        // React garden
        reactPlants(to: mood, intensity: intensity, previous: previous)

        // Save
        persistence.saveState(state)
        persistence.saveWidgetCache(WidgetStateCache(from: state))

        // Queue animation
        queueMoodTransitionAnimation(from: previous, to: mood)
    }

    // MARK: - Plant Reactions

    private func reactPlants(to mood: MoodState, intensity: Double, previous: MoodState) {
        for i in state.activePlants.indices {
            let plant = state.activePlants[i]
            if plant.species.thrivingMoods.contains(mood) {
                // Plant thrives
                state.activePlants[i].health = min(1.0, plant.health + 0.05)
                state.activePlants[i].bloomIntensity = min(1.0, plant.bloomIntensity + 0.1)
                // Possibly advance growth stage
                let daysSincePlanted = Date().timeIntervalSince(plant.plantedDate) / 86400
                if daysSincePlanted > Double(plant.growthStage.rawValue * 7) && plant.growthStage < .ancient {
                    state.activePlants[i].growthStage = GrowthStage(rawValue: plant.growthStage.rawValue + 1) ?? plant.growthStage
                    pendingAnimations.append(.plantGrowth(plantID: plant.id, newStage: state.activePlants[i].growthStage))
                }
            } else if mood == .overwhelmed && intensity > 0.7 {
                // Plants suffer in storms
                state.activePlants[i].health = max(0.1, plant.health - 0.02)
                state.activePlants[i].bloomIntensity = max(0.0, plant.bloomIntensity - 0.05)
            }
        }
    }

    // MARK: - Focus Session Management

    public func startFocusSession(duration: TimeInterval) {
        let session = FocusSession(
            targetDuration: duration,
            moodBefore: state.mood
        )
        state.currentFocusSession = session
        persistence.saveState(state)
    }

    public func endFocusSession(moodAfter: MoodState, heartRateAvg: Double? = nil) {
        guard var session = state.currentFocusSession else { return }
        session.endTime = Date()
        session.moodAfter = moodAfter
        session.heartRateAvg = heartRateAvg
        session.completionRatio = min(1.0, session.actualDuration / session.targetDuration)
        state.currentFocusSession = nil
        state.totalSessions += 1

        // Add XP to relevant plant
        if let idx = state.activePlants.indices.randomElement() {
            state.activePlants[idx].health = min(1.0, state.activePlants[idx].health + session.completionRatio * 0.1)
        }

        var sessions = persistence.loadFocusSessions()
        sessions.append(session)
        persistence.saveFocusSessions(sessions)
        persistence.saveState(state)

        pendingAnimations.append(.focusComplete(ratio: session.completionRatio))
    }

    public func recordInterruption() {
        state.currentFocusSession?.interruptions += 1
        persistence.saveState(state)
    }

    // MARK: - Heart Rate Integration

    public func processHeartRateUpdate(_ bpm: Double) {
        state.lastHeartRate = bpm
        // Stress spike threshold: 110 bpm at rest
        if bpm > 110 {
            let spike = min(1.0, (bpm - 110) / 40.0)
            state.stressLevel = min(1.0, state.stressLevel + spike * 0.3)
            pendingAnimations.append(.stressSpike(intensity: spike))
        }
        persistence.saveState(state)
    }

    // MARK: - Plant Planting

    public func plantSeed(species: PlantSpecies, at position: PlantPosition) {
        guard state.activePlants.count < 12 else { return }  // Max 12 plants
        let plant = GardenPlant(species: species, position: position, associatedMood: state.mood)
        state.activePlants.append(plant)
        pendingAnimations.append(.seedPlanted(plantID: plant.id))
        persistence.saveState(state)
    }

    // MARK: - Insight Integration

    public func addInsight(_ insight: GardenInsight) {
        state.recentInsights.insert(insight, at: 0)
        if state.recentInsights.count > 10 { state.recentInsights.removeLast() }
        var all = persistence.loadInsights()
        all.insert(insight, at: 0)
        persistence.saveInsights(all)
        persistence.saveState(state)
    }

    // MARK: - Weather Interpolation (runs on all platforms)

    private func startWeatherInterpolation() {
        weatherTimer = Timer
            .publish(every: 0.1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.interpolateWeather()
            }
    }

    private func interpolateWeather() {
        let speed = 0.02  // interpolation speed
        func lerp(_ a: Double, _ b: Double) -> Double { a + (b - a) * speed }

        state.weatherParticles.rainIntensity    = lerp(state.weatherParticles.rainIntensity, targetWeather.rainIntensity)
        state.weatherParticles.cloudCoverage    = lerp(state.weatherParticles.cloudCoverage, targetWeather.cloudCoverage)
        state.weatherParticles.windStrength     = lerp(state.weatherParticles.windStrength, targetWeather.windStrength)
        state.weatherParticles.sunIntensity     = lerp(state.weatherParticles.sunIntensity, targetWeather.sunIntensity)
        state.weatherParticles.fogDensity       = lerp(state.weatherParticles.fogDensity, targetWeather.fogDensity)
        state.weatherParticles.lightningProbability = lerp(state.weatherParticles.lightningProbability, targetWeather.lightningProbability)

        weatherTransition.currentWeather = state.weatherParticles
    }

    // MARK: - Daily Growth Cycle

    private func startGrowthCycle() {
        // Every hour, plants naturally grow a tiny amount
        growthTimer = Timer
            .publish(every: 3600, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.applyDailyGrowth()
            }
    }

    private func applyDailyGrowth() {
        for i in state.activePlants.indices {
            state.activePlants[i].health = min(1.0, state.activePlants[i].health + 0.01)
        }
        persistence.saveState(state)
    }

    // MARK: - Animation Queue

    private func queueMoodTransitionAnimation(from: MoodState, to: MoodState) {
        pendingAnimations.append(.moodTransition(from: from, to: to))
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
            self?.pendingAnimations.removeAll { if case .moodTransition = $0 { return true }; return false }
        }
    }

    public func clearAnimation(_ animation: GardenAnimation) {
        pendingAnimations.removeAll { $0.id == animation.id }
    }
}

// MARK: - Weather Transition Observable

public class WeatherTransition: ObservableObject {
    @Published public var currentWeather: WeatherState = WeatherState()
    public init() {}
}

// MARK: - Garden Animation Events

public enum GardenAnimation: Identifiable {
    case moodTransition(from: MoodState, to: MoodState)
    case plantGrowth(plantID: UUID, newStage: GrowthStage)
    case seedPlanted(plantID: UUID)
    case focusComplete(ratio: Double)
    case stressSpike(intensity: Double)
    case lightningStrike
    case rainStart
    case sunrise

    public var id: String {
        switch self {
        case .moodTransition(let f, let t):  return "mood_\(f.rawValue)_\(t.rawValue)"
        case .plantGrowth(let id, _):        return "growth_\(id)"
        case .seedPlanted(let id):           return "seed_\(id)"
        case .focusComplete(let r):          return "focus_\(r)"
        case .stressSpike(let i):            return "stress_\(i)"
        case .lightningStrike:               return "lightning"
        case .rainStart:                     return "rain"
        case .sunrise:                       return "sunrise"
        }
    }
}
