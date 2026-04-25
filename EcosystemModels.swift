// MindGarden — Shared Models
// Supports: iOS, macOS, watchOS
// Persisted via App Group UserDefaults + CloudKit sync

import Foundation
import Combine

// MARK: - Core Mood Model

public enum MoodState: String, Codable, CaseIterable, Identifiable {
    case serene    = "serene"
    case calm      = "calm"
    case neutral   = "neutral"
    case anxious   = "anxious"
    case overwhelmed = "overwhelmed"
    case joyful    = "joyful"
    case focused   = "focused"
    case exhausted = "exhausted"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .serene:      return "Serene"
        case .calm:        return "Calm"
        case .neutral:     return "Neutral"
        case .anxious:     return "Anxious"
        case .overwhelmed: return "Overwhelmed"
        case .joyful:      return "Joyful"
        case .focused:     return "Focused"
        case .exhausted:   return "Exhausted"
        }
    }

    /// Maps mood to garden weather intensity (0.0 = clear, 1.0 = storm)
    public var environmentIntensity: Double {
        switch self {
        case .serene:      return 0.0
        case .calm:        return 0.1
        case .joyful:      return 0.15
        case .focused:     return 0.2
        case .neutral:     return 0.3
        case .exhausted:   return 0.5
        case .anxious:     return 0.7
        case .overwhelmed: return 1.0
        }
    }

    /// Primary color representing this mood (as hex string for cross-platform)
    public var colorHex: String {
        switch self {
        case .serene:      return "#A8D8EA"
        case .calm:        return "#B8E0D2"
        case .neutral:     return "#D4E8C2"
        case .anxious:     return "#F9C784"
        case .overwhelmed: return "#D4496A"
        case .joyful:      return "#FFD93D"
        case .focused:     return "#6BCB77"
        case .exhausted:   return "#8B8FA8"
        }
    }

    /// Haptic feedback pattern identifier
    public var hapticPattern: HapticPattern {
        switch self {
        case .serene, .calm, .joyful: return .gentle
        case .neutral, .focused:      return .medium
        case .exhausted, .anxious:    return .urgent
        case .overwhelmed:            return .intense
        }
    }
}

// MARK: - Haptic Pattern

public enum HapticPattern: String, Codable {
    case gentle, medium, urgent, intense
}

// MARK: - Garden Plant Model

public struct GardenPlant: Identifiable, Codable {
    public let id: UUID
    public var species: PlantSpecies
    public var position: PlantPosition
    public var growthStage: GrowthStage
    public var health: Double          // 0.0 – 1.0
    public var bloomIntensity: Double  // 0.0 – 1.0
    public var plantedDate: Date
    public var associatedMood: MoodState

    public init(
        id: UUID = UUID(),
        species: PlantSpecies,
        position: PlantPosition,
        growthStage: GrowthStage = .seed,
        health: Double = 1.0,
        bloomIntensity: Double = 0.0,
        plantedDate: Date = Date(),
        associatedMood: MoodState
    ) {
        self.id = id
        self.species = species
        self.position = position
        self.growthStage = growthStage
        self.health = health
        self.bloomIntensity = bloomIntensity
        self.plantedDate = plantedDate
        self.associatedMood = associatedMood
    }
}

public enum PlantSpecies: String, Codable, CaseIterable {
    case lavender    = "lavender"
    case oak         = "oak"
    case cherry      = "cherry_blossom"
    case cactus      = "cactus"
    case moss        = "moss"
    case sunflower   = "sunflower"
    case fern        = "fern"
    case lotus       = "lotus"

    public var displayName: String { rawValue.replacingOccurrences(of: "_", with: " ").capitalized }

    /// Which moods cause this plant to thrive
    public var thrivingMoods: Set<MoodState> {
        switch self {
        case .lavender:  return [.calm, .serene]
        case .oak:       return [.focused, .neutral]
        case .cherry:    return [.joyful, .serene]
        case .cactus:    return [.anxious, .overwhelmed]
        case .moss:      return [.exhausted, .neutral]
        case .sunflower: return [.joyful, .focused]
        case .fern:      return [.calm, .exhausted]
        case .lotus:     return [.serene, .overwhelmed]
        }
    }
}

public enum GrowthStage: Int, Codable, CaseIterable, Comparable {
    case seed     = 0
    case sprout   = 1
    case juvenile = 2
    case mature   = 3
    case blooming = 4
    case ancient  = 5

    public static func < (lhs: GrowthStage, rhs: GrowthStage) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

public struct PlantPosition: Codable {
    public var x: Double  // 0.0 – 1.0 normalized
    public var y: Double  // 0.0 – 1.0 normalized
    public var layer: Int // 0 = background, higher = foreground

    public init(x: Double, y: Double, layer: Int = 0) {
        self.x = x
        self.y = y
        self.layer = layer
    }
}

// MARK: - Focus Session Model

public struct FocusSession: Identifiable, Codable {
    public let id: UUID
    public var startTime: Date
    public var endTime: Date?
    public var targetDuration: TimeInterval
    public var interruptions: Int
    public var completionRatio: Double  // 0.0 – 1.0
    public var moodBefore: MoodState
    public var moodAfter: MoodState?
    public var heartRateAvg: Double?

    public var isCompleted: Bool { endTime != nil }

    public var actualDuration: TimeInterval {
        guard let end = endTime else { return Date().timeIntervalSince(startTime) }
        return end.timeIntervalSince(startTime)
    }

    public init(
        id: UUID = UUID(),
        startTime: Date = Date(),
        targetDuration: TimeInterval,
        moodBefore: MoodState,
        interruptions: Int = 0,
        completionRatio: Double = 0.0
    ) {
        self.id = id
        self.startTime = startTime
        self.targetDuration = targetDuration
        self.moodBefore = moodBefore
        self.interruptions = interruptions
        self.completionRatio = completionRatio
    }
}

// MARK: - Insight Model

public struct GardenInsight: Identifiable, Codable {
    public let id: UUID
    public let generatedAt: Date
    public let category: InsightCategory
    public let title: String
    public let body: String
    public let confidenceScore: Double  // 0.0 – 1.0
    public var isRead: Bool

    public init(
        id: UUID = UUID(),
        generatedAt: Date = Date(),
        category: InsightCategory,
        title: String,
        body: String,
        confidenceScore: Double,
        isRead: Bool = false
    ) {
        self.id = id
        self.generatedAt = generatedAt
        self.category = category
        self.title = title
        self.body = body
        self.confidenceScore = confidenceScore
        self.isRead = isRead
    }
}

public enum InsightCategory: String, Codable, CaseIterable {
    case pattern     = "Pattern Detected"
    case achievement = "Achievement"
    case suggestion  = "Suggestion"
    case milestone   = "Milestone"
    case warning     = "Check-In"
}

// MARK: - Core Ecosystem State

public struct EcosystemState: Codable {
    public var mood: MoodState
    public var moodIntensity: Double        // 0.0 – 1.0 (Crown/slider input)
    public var focusScore: Double           // rolling 7-day average
    public var stressLevel: Double          // derived from mood + HR
    public var balanceIndex: Double         // holistic health metric
    public var lastUpdated: Date
    public var lastHeartRate: Double?
    public var currentFocusSession: FocusSession?
    public var activePlants: [GardenPlant]
    public var recentInsights: [GardenInsight]
    public var streakDays: Int
    public var totalSessions: Int
    public var weatherParticles: WeatherState

    public init() {
        self.mood = .neutral
        self.moodIntensity = 0.5
        self.focusScore = 0.5
        self.stressLevel = 0.3
        self.balanceIndex = 0.6
        self.lastUpdated = Date()
        self.activePlants = EcosystemState.defaultGarden()
        self.recentInsights = []
        self.streakDays = 0
        self.totalSessions = 0
        self.weatherParticles = WeatherState()
    }

    private static func defaultGarden() -> [GardenPlant] {
        [
            GardenPlant(species: .oak, position: PlantPosition(x: 0.5, y: 0.45, layer: 1), growthStage: .juvenile, associatedMood: .neutral),
            GardenPlant(species: .lavender, position: PlantPosition(x: 0.2, y: 0.65, layer: 0), growthStage: .mature, associatedMood: .calm),
            GardenPlant(species: .moss, position: PlantPosition(x: 0.8, y: 0.7, layer: 0), growthStage: .mature, associatedMood: .neutral),
            GardenPlant(species: .fern, position: PlantPosition(x: 0.1, y: 0.75, layer: 0), growthStage: .sprout, associatedMood: .calm),
        ]
    }
}

// MARK: - Weather / Particle State

public struct WeatherState: Codable {
    public var rainIntensity: Double    // 0.0 – 1.0
    public var windStrength: Double     // 0.0 – 1.0
    public var cloudCoverage: Double    // 0.0 – 1.0
    public var lightningProbability: Double
    public var fogDensity: Double
    public var sunIntensity: Double     // 0.0 – 1.0

    public init() {
        self.rainIntensity = 0.0
        self.windStrength = 0.1
        self.cloudCoverage = 0.2
        self.lightningProbability = 0.0
        self.fogDensity = 0.0
        self.sunIntensity = 0.8
    }

    /// Derive weather from mood
    public static func from(mood: MoodState, intensity: Double) -> WeatherState {
        var w = WeatherState()
        let i = mood.environmentIntensity * intensity
        w.rainIntensity = min(1.0, i * 1.2)
        w.cloudCoverage = min(1.0, i * 1.5)
        w.windStrength = min(1.0, i * 0.9)
        w.lightningProbability = mood == .overwhelmed ? intensity * 0.4 : 0.0
        w.fogDensity = mood == .exhausted ? intensity * 0.6 : 0.0
        w.sunIntensity = max(0.0, 1.0 - i * 1.3)
        return w
    }
}

// MARK: - Watch ↔ Phone Message Protocol

public enum WatchMessage {
    public struct Keys {
        public static let type      = "msg_type"
        public static let mood      = "mood"
        public static let intensity = "intensity"
        public static let heartRate = "heart_rate"
        public static let event     = "event"
        public static let timestamp = "timestamp"
        public static let sessionID = "session_id"
    }

    public enum MessageType: String {
        case moodUpdate      = "mood_update"
        case heartRateSpike  = "hr_spike"
        case focusStart      = "focus_start"
        case focusEnd        = "focus_end"
        case breathComplete  = "breath_complete"
        case stateRequest    = "state_request"
        case stateResponse   = "state_response"
    }
}

// MARK: - Mood Log Entry (for Analytics)

public struct MoodLogEntry: Identifiable, Codable {
    public let id: UUID
    public let timestamp: Date
    public let mood: MoodState
    public let intensity: Double
    public let source: LogSource
    public var heartRate: Double?
    public var notes: String?

    public init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        mood: MoodState,
        intensity: Double,
        source: LogSource,
        heartRate: Double? = nil,
        notes: String? = nil
    ) {
        self.id = id
        self.timestamp = timestamp
        self.mood = mood
        self.intensity = intensity
        self.source = source
        self.heartRate = heartRate
        self.notes = notes
    }
}

public enum LogSource: String, Codable {
    case phone  = "iPhone"
    case watch  = "Apple Watch"
    case mac    = "Mac"
    case widget = "Widget"
    case auto   = "Automatic"
}
