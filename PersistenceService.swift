// MindGarden — Shared Persistence Service
// Handles App Group UserDefaults + CloudKit-ready JSON encoding

import Foundation
import Combine

// MARK: - App Group Constants

public enum AppGroupConfig {
    /// Replace with your actual App Group identifier
    public static let suiteName = "group.com.mindgarden.ecosystem"

    public enum Keys {
        public static let ecosystemState  = "ecosystem_state_v2"
        public static let moodLog         = "mood_log_v2"
        public static let focusSessions   = "focus_sessions_v2"
        public static let insights        = "insights_v2"
        public static let userPreferences = "user_preferences_v1"
        public static let streakData      = "streak_data_v1"
        public static let widgetCache     = "widget_cache_v1"
        public static let liveActivityID  = "live_activity_id_v1"
    }
}

// MARK: - Persistence Service

public final class PersistenceService: ObservableObject {
    public static let shared = PersistenceService()

    private let defaults: UserDefaults
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    /// Combine subject that fires whenever state changes on disk (e.g. from Widget)
    private var observationTimer: AnyCancellable?
    @Published public var stateChangedExternally = false

    private init() {
        self.defaults = UserDefaults(suiteName: AppGroupConfig.suiteName)
                        ?? UserDefaults.standard
        encoder.dateEncodingStrategy = .iso8601
        decoder.dateDecodingStrategy = .iso8601
        startExternalChangeObservation()
    }

    // MARK: - EcosystemState

    public func loadState() -> EcosystemState {
        guard let data = defaults.data(forKey: AppGroupConfig.Keys.ecosystemState),
              let state = try? decoder.decode(EcosystemState.self, from: data) else {
            return EcosystemState()
        }
        return state
    }

    public func saveState(_ state: EcosystemState) {
        guard let data = try? encoder.encode(state) else { return }
        defaults.set(data, forKey: AppGroupConfig.Keys.ecosystemState)
        defaults.synchronize()
        notifyWidgets()
    }

    // MARK: - Mood Log

    public func loadMoodLog() -> [MoodLogEntry] {
        guard let data = defaults.data(forKey: AppGroupConfig.Keys.moodLog),
              let log = try? decoder.decode([MoodLogEntry].self, from: data) else {
            return []
        }
        return log
    }

    public func appendMoodEntry(_ entry: MoodLogEntry) {
        var log = loadMoodLog()
        log.append(entry)
        // Keep last 365 days only
        let cutoff = Calendar.current.date(byAdding: .year, value: -1, to: Date()) ?? Date()
        log = log.filter { $0.timestamp > cutoff }
        guard let data = try? encoder.encode(log) else { return }
        defaults.set(data, forKey: AppGroupConfig.Keys.moodLog)
        defaults.synchronize()
    }

    // MARK: - Focus Sessions

    public func loadFocusSessions() -> [FocusSession] {
        guard let data = defaults.data(forKey: AppGroupConfig.Keys.focusSessions),
              let sessions = try? decoder.decode([FocusSession].self, from: data) else {
            return []
        }
        return sessions
    }

    public func saveFocusSessions(_ sessions: [FocusSession]) {
        guard let data = try? encoder.encode(sessions) else { return }
        defaults.set(data, forKey: AppGroupConfig.Keys.focusSessions)
        defaults.synchronize()
    }

    // MARK: - Insights

    public func loadInsights() -> [GardenInsight] {
        guard let data = defaults.data(forKey: AppGroupConfig.Keys.insights),
              let insights = try? decoder.decode([GardenInsight].self, from: data) else {
            return []
        }
        return insights
    }

    public func saveInsights(_ insights: [GardenInsight]) {
        guard let data = try? encoder.encode(insights) else { return }
        defaults.set(data, forKey: AppGroupConfig.Keys.insights)
        defaults.synchronize()
    }

    // MARK: - Widget Cache (lightweight snapshot for WidgetKit)

    public func saveWidgetCache(_ cache: WidgetStateCache) {
        guard let data = try? encoder.encode(cache) else { return }
        defaults.set(data, forKey: AppGroupConfig.Keys.widgetCache)
        defaults.synchronize()
    }

    public func loadWidgetCache() -> WidgetStateCache {
        guard let data = defaults.data(forKey: AppGroupConfig.Keys.widgetCache),
              let cache = try? decoder.decode(WidgetStateCache.self, from: data) else {
            return WidgetStateCache()
        }
        return cache
    }

    // MARK: - Live Activity ID

    public func saveLiveActivityID(_ id: String?) {
        defaults.set(id, forKey: AppGroupConfig.Keys.liveActivityID)
    }

    public func loadLiveActivityID() -> String? {
        defaults.string(forKey: AppGroupConfig.Keys.liveActivityID)
    }

    // MARK: - Widget Reload

    private func notifyWidgets() {
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }

    // MARK: - External Change Detection (for iCloud / widget writes)

    private func startExternalChangeObservation() {
        observationTimer = Timer
            .publish(every: 2.0, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.defaults.synchronize()
            }
    }
}

// MARK: - Widget State Cache

public struct WidgetStateCache: Codable {
    public var mood: MoodState
    public var balanceIndex: Double
    public var streakDays: Int
    public var lastUpdated: Date
    public var weatherState: WeatherState
    public var primaryPlantSpecies: PlantSpecies?
    public var primaryPlantStage: GrowthStage?

    public init() {
        self.mood = .neutral
        self.balanceIndex = 0.6
        self.streakDays = 0
        self.lastUpdated = Date()
        self.weatherState = WeatherState()
    }

    public init(from state: EcosystemState) {
        self.mood = state.mood
        self.balanceIndex = state.balanceIndex
        self.streakDays = state.streakDays
        self.lastUpdated = state.lastUpdated
        self.weatherState = state.weatherParticles
        self.primaryPlantSpecies = state.activePlants.max(by: { $0.growthStage < $1.growthStage })?.species
        self.primaryPlantStage = state.activePlants.max(by: { $0.growthStage < $1.growthStage })?.growthStage
    }
}

// MARK: - Streak Calculator

public struct StreakCalculator {
    public static func calculateStreak(from log: [MoodLogEntry]) -> Int {
        guard !log.isEmpty else { return 0 }

        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        var streak = 0
        var checkDate = today

        while true {
            let hasEntry = log.contains { entry in
                calendar.isDate(entry.timestamp, inSameDayAs: checkDate)
            }
            if hasEntry {
                streak += 1
                guard let prev = calendar.date(byAdding: .day, value: -1, to: checkDate) else { break }
                checkDate = prev
            } else {
                break
            }
        }
        return streak
    }

    public static func balanceIndex(from log: [MoodLogEntry], sessions: [FocusSession]) -> Double {
        guard !log.isEmpty else { return 0.5 }

        // Last 7 days
        let cutoff = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        let recent = log.filter { $0.timestamp > cutoff }
        guard !recent.isEmpty else { return 0.5 }

        // Average inverse stress (calm moods score high)
        let moodScore = recent.map { 1.0 - $0.mood.environmentIntensity }.reduce(0, +) / Double(recent.count)

        // Focus completion ratio
        let recentSessions = sessions.filter { ($0.endTime ?? Date()) > cutoff }
        let focusScore = recentSessions.isEmpty ? 0.5 : recentSessions.map(\.completionRatio).reduce(0, +) / Double(recentSessions.count)

        // Weighted blend
        return moodScore * 0.6 + focusScore * 0.4
    }
}
