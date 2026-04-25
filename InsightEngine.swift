// MindGarden — InsightEngine.swift
// Analyzes mood logs and session history to generate meaningful insights

import Foundation
import Combine

// MARK: - Insight Engine

public final class InsightEngine: ObservableObject {
    @Published public var latestInsights: [GardenInsight] = []

    private let persistence: PersistenceService
    private let calendar = Calendar.current

    public init(persistence: PersistenceService = .shared) {
        self.persistence = persistence
    }

    // MARK: - Analysis Pipeline

    /// Run the full insight analysis and return new insights
    @discardableResult
    public func analyze() -> [GardenInsight] {
        let log = persistence.loadMoodLog()
        let sessions = persistence.loadFocusSessions()
        var insights: [GardenInsight] = []

        insights += detectMoodPatterns(log: log)
        insights += detectStreakMilestones(log: log)
        insights += detectFocusProgress(sessions: sessions)
        insights += detectStressSpikes(log: log)
        insights += detectBalanceAchievements(log: log, sessions: sessions)

        // Deduplicate: don't repeat same category insight within 24h
        let existingInsights = persistence.loadInsights()
        let filtered = insights.filter { new in
            !existingInsights.contains { existing in
                existing.category == new.category &&
                existing.title == new.title &&
                calendar.isDateInToday(existing.generatedAt)
            }
        }

        // Save
        var all = existingInsights
        all.insert(contentsOf: filtered, at: 0)
        persistence.saveInsights(Array(all.prefix(50)))  // Keep 50 max

        latestInsights = Array(all.prefix(10))
        return filtered
    }

    // MARK: - Pattern Detection

    private func detectMoodPatterns(log: [MoodLogEntry]) -> [GardenInsight] {
        guard log.count >= 7 else { return [] }
        var insights: [GardenInsight] = []

        let recent14 = log.filter {
            calendar.date(byAdding: .day, value: -14, to: Date()).map { $0.timestamp > $0 } ?? false
        }
        _ = recent14  // Used for pattern analysis below

        // Morning vs Evening mood analysis
        let morningEntries = log.filter { entry in
            let hour = calendar.component(.hour, from: entry.timestamp)
            return hour >= 6 && hour < 12
        }
        let eveningEntries = log.filter { entry in
            let hour = calendar.component(.hour, from: entry.timestamp)
            return hour >= 18 && hour < 23
        }

        if morningEntries.count >= 5 && eveningEntries.count >= 5 {
            let morningStress = morningEntries.map { $0.mood.environmentIntensity }.average()
            let eveningStress = eveningEntries.map { $0.mood.environmentIntensity }.average()

            if eveningStress - morningStress > 0.25 {
                insights.append(GardenInsight(
                    category: .pattern,
                    title: "Stress Accumulates By Evening",
                    body: "Your mornings tend to feel clearer, but stress builds as the day progresses. Consider a short midday reset—even 5 minutes of breathing can interrupt this cycle.",
                    confidenceScore: min(0.95, Double(morningEntries.count) / 20.0)
                ))
            } else if morningStress - eveningStress > 0.2 {
                insights.append(GardenInsight(
                    category: .pattern,
                    title: "You Wind Down Well",
                    body: "Your evenings consistently feel calmer than your mornings. You have effective end-of-day routines—your garden reflects this with evening blooms.",
                    confidenceScore: 0.85
                ))
            }
        }

        // Weekday vs Weekend pattern
        let weekdayEntries = log.filter { !calendar.isDateInWeekend($0.timestamp) }
        let weekendEntries = log.filter { calendar.isDateInWeekend($0.timestamp) }

        if weekdayEntries.count >= 5 && weekendEntries.count >= 2 {
            let weekdayStress = weekdayEntries.map { $0.mood.environmentIntensity }.average()
            let weekendStress = weekendEntries.map { $0.mood.environmentIntensity }.average()

            if weekdayStress - weekendStress > 0.3 {
                insights.append(GardenInsight(
                    category: .pattern,
                    title: "Weekdays Take Their Toll",
                    body: "Your garden is noticeably stormier on weekdays. Your stress score is \(Int((weekdayStress - weekendStress) * 100))% higher on work days. Consider what small weekday rituals could act as anchors.",
                    confidenceScore: 0.88
                ))
            }
        }

        return insights
    }

    private func detectStreakMilestones(log: [MoodLogEntry]) -> [GardenInsight] {
        let streak = StreakCalculator.calculateStreak(from: log)
        var insights: [GardenInsight] = []

        let milestones = [3, 7, 14, 21, 30, 60, 90, 180, 365]
        if milestones.contains(streak) {
            let messages: [Int: (String, String)] = [
                3:   ("3-Day Habit Forming", "Three days in a row. The first roots are taking hold in your garden. Habits form one day at a time."),
                7:   ("One Week of Awareness", "A full week of checking in with yourself. Your oak has grown its first strong branch."),
                14:  ("Two-Week Milestone", "Fourteen consecutive days. Your emotional awareness is becoming a genuine practice."),
                21:  ("21 Days — A New Habit", "Science suggests habits take ~21 days to form. Your garden reflects this: the soil is now rich with memory."),
                30:  ("One Month of Growth", "Thirty days. Your mind-garden has entered its first season. You're building something lasting."),
                60:  ("Two Months Strong", "Two months of continuous cultivation. Your ancient oak stands as testament to your consistency."),
                90:  ("Season Complete", "A full season—90 days. Your garden has weathered storms and sunlit days alike. This is mastery."),
                180: ("Half a Year", "180 days. You've made emotional awareness part of who you are."),
                365: ("One Full Year 🌍", "A complete cycle around the sun with your garden. Your ecosystem is fully alive and thriving."),
            ]

            if let (title, body) = messages[streak] {
                insights.append(GardenInsight(
                    category: .milestone,
                    title: title,
                    body: body,
                    confidenceScore: 1.0
                ))
            }
        }

        return insights
    }

    private func detectFocusProgress(sessions: [FocusSession]) -> [GardenInsight] {
        guard sessions.count >= 3 else { return [] }
        var insights: [GardenInsight] = []

        let recent = sessions.suffix(10)
        let avgCompletion = recent.map(\.completionRatio).average()
        let avgInterruptions = recent.map { Double($0.interruptions) }.average()

        if avgCompletion > 0.85 {
            insights.append(GardenInsight(
                category: .achievement,
                title: "Deep Focus Achieved",
                body: "Your last \(recent.count) focus sessions averaged \(Int(avgCompletion * 100))% completion. Deep work is becoming natural for you.",
                confidenceScore: 0.9
            ))
        }

        if avgInterruptions < 1.0 && sessions.count >= 5 {
            insights.append(GardenInsight(
                category: .achievement,
                title: "Interruption Mastery",
                body: "You're averaging under 1 interruption per session—a sign of strong attentional control. Your sunflowers are blooming.",
                confidenceScore: 0.85
            ))
        }

        // Mood shift after focus
        let sessionsWithAfter = sessions.filter { $0.moodAfter != nil }
        if sessionsWithAfter.count >= 3 {
            let improvements = sessionsWithAfter.filter { s in
                s.moodBefore.environmentIntensity > s.moodAfter!.environmentIntensity
            }
            let ratio = Double(improvements.count) / Double(sessionsWithAfter.count)
            if ratio > 0.7 {
                insights.append(GardenInsight(
                    category: .suggestion,
                    title: "Focus Sessions Calm You",
                    body: "In \(Int(ratio * 100))% of your sessions, your mood improves afterward. Focus work is one of your most effective stress-relief tools.",
                    confidenceScore: ratio
                ))
            }
        }

        return insights
    }

    private func detectStressSpikes(log: [MoodLogEntry]) -> [GardenInsight] {
        guard log.count >= 5 else { return [] }
        var insights: [GardenInsight] = []

        // Detect consecutive high-stress days
        let last7 = Array(log.suffix(20)).filter {
            $0.timestamp > Calendar.current.date(byAdding: .day, value: -7, to: Date())!
        }
        let highStressDays = last7.filter { $0.mood.environmentIntensity > 0.6 }

        if Double(highStressDays.count) / Double(max(last7.count, 1)) > 0.6 {
            insights.append(GardenInsight(
                category: .warning,
                title: "Storm Season in Your Garden",
                body: "Most of your recent check-ins have been in higher-stress states. Your ecosystem is resilient, but it's asking for gentleness. A short walk or breathing exercise might ease the weather.",
                confidenceScore: 0.82
            ))
        }

        return insights
    }

    private func detectBalanceAchievements(log: [MoodLogEntry], sessions: [FocusSession]) -> [GardenInsight] {
        let balance = StreakCalculator.balanceIndex(from: log, sessions: sessions)
        var insights: [GardenInsight] = []

        if balance > 0.8 {
            insights.append(GardenInsight(
                category: .achievement,
                title: "Ecosystem in Harmony",
                body: "Your balance index has reached \(Int(balance * 100))/100—a rare achievement. Mood, focus, and consistency are all aligned. Your garden is thriving.",
                confidenceScore: 0.95
            ))
        }

        return insights
    }
}

// MARK: - Array Extensions

private extension Array where Element == Double {
    func average() -> Double {
        guard !isEmpty else { return 0 }
        return reduce(0, +) / Double(count)
    }
}
