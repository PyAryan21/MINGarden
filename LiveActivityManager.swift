// MindGarden — LiveActivityManager.swift (iOS)
// Dynamic Island + Lock Screen Live Activity for active Focus Sessions

#if os(iOS)
import ActivityKit
import SwiftUI
import Foundation

// MARK: - Live Activity Attributes

struct MindGardenActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var focusProgress: Double       // 0.0 – 1.0
        var timeRemaining: Int          // seconds
        var mood: String                // MoodState rawValue
        var moodColorHex: String
        var interruptions: Int
        var sessionLabel: String        // e.g. "Deep Work · 25 min"
    }

    var sessionID: String
    var targetDuration: Int             // seconds
    var plantSpecies: String            // for icon hint
}

// MARK: - Live Activity Manager

@MainActor
public final class LiveActivityManager: ObservableObject {
    public static let shared = LiveActivityManager()

    @Published public var isActivityActive: Bool = false
    private var currentActivity: Activity<MindGardenActivityAttributes>?

    private init() {
        isActivityActive = ActivityAuthorizationInfo().areActivitiesEnabled
    }

    // MARK: - Start Activity

    public func startActivity(
        sessionID: String,
        targetMinutes: Int,
        mood: MoodState,
        species: PlantSpecies
    ) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        let attributes = MindGardenActivityAttributes(
            sessionID: sessionID,
            targetDuration: targetMinutes * 60,
            plantSpecies: species.rawValue
        )

        let state = MindGardenActivityAttributes.ContentState(
            focusProgress: 0.0,
            timeRemaining: targetMinutes * 60,
            mood: mood.rawValue,
            moodColorHex: mood.colorHex,
            interruptions: 0,
            sessionLabel: "Focus · \(targetMinutes) min"
        )

        do {
            currentActivity = try Activity.request(
                attributes: attributes,
                content: .init(state: state, staleDate: Date().addingTimeInterval(Double(targetMinutes * 60 + 30))),
                pushType: nil
            )
            isActivityActive = true
            PersistenceService.shared.saveLiveActivityID(currentActivity?.id)
        } catch {
            print("[LiveActivity] Failed to start: \(error)")
        }
    }

    // MARK: - Update Activity

    public func updateActivity(progress: Double, timeRemaining: Int, interruptions: Int, mood: MoodState) {
        guard let activity = currentActivity else { return }

        let state = MindGardenActivityAttributes.ContentState(
            focusProgress: progress,
            timeRemaining: timeRemaining,
            mood: mood.rawValue,
            moodColorHex: mood.colorHex,
            interruptions: interruptions,
            sessionLabel: activity.attributes.plantSpecies.isEmpty ? "Focus Session" : "Focus · Growing"
        )

        Task {
            await activity.update(.init(state: state, staleDate: Date().addingTimeInterval(Double(timeRemaining + 5))))
        }
    }

    // MARK: - End Activity

    public func endActivity(completionRatio: Double, mood: MoodState) {
        guard let activity = currentActivity else { return }

        let finalState = MindGardenActivityAttributes.ContentState(
            focusProgress: completionRatio,
            timeRemaining: 0,
            mood: mood.rawValue,
            moodColorHex: mood.colorHex,
            interruptions: 0,
            sessionLabel: completionRatio >= 0.9 ? "Session Complete 🌱" : "Session Ended"
        )

        Task {
            await activity.end(.init(state: finalState, staleDate: .now), dismissalPolicy: .after(.now + 5))
        }

        currentActivity = nil
        isActivityActive = false
        PersistenceService.shared.saveLiveActivityID(nil)
    }
}

// MARK: - Dynamic Island Live Activity Views
// Note: These are defined in the Widget Extension target
// but shown here as reference for the main app context

extension MindGardenActivityAttributes.ContentState {
    var progressColor: Color {
        switch focusProgress {
        case 0.8...: return Color(hex: "#6BCB77")
        case 0.5...: return Color(hex: "#FFD93D")
        default:     return Color(hex: moodColorHex)
        }
    }

    var formattedTime: String {
        let m = timeRemaining / 60
        let s = timeRemaining % 60
        return String(format: "%d:%02d", m, s)
    }
}

// MARK: - Live Activity Widget Views (Widget Extension)

// Compact Leading — appears in Dynamic Island pill
struct MindGardenLeadingView: View {
    let state: MindGardenActivityAttributes.ContentState

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "leaf.fill")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(state.progressColor)
            Text(state.formattedTime)
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundStyle(.white)
        }
    }
}

// Compact Trailing — progress arc
struct MindGardenTrailingView: View {
    let state: MindGardenActivityAttributes.ContentState

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.2), lineWidth: 3)
                .frame(width: 26, height: 26)
            Circle()
                .trim(from: 0, to: state.focusProgress)
                .stroke(state.progressColor, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .frame(width: 26, height: 26)
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 1.0), value: state.focusProgress)
        }
    }
}

// Expanded — full Dynamic Island expansion
struct MindGardenExpandedView: View {
    let state: MindGardenActivityAttributes.ContentState

    var body: some View {
        HStack(spacing: 16) {
            // Progress ring
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.15), lineWidth: 5)
                Circle()
                    .trim(from: 0, to: state.focusProgress)
                    .stroke(state.progressColor, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 1) {
                    Text(state.formattedTime)
                        .font(.system(size: 14, weight: .bold, design: .monospaced))
                        .foregroundStyle(.white)
                    Text("\(Int(state.focusProgress * 100))%")
                        .font(.system(size: 9))
                        .foregroundStyle(.white.opacity(0.6))
                }
            }
            .frame(width: 60, height: 60)

            VStack(alignment: .leading, spacing: 4) {
                Text(state.sessionLabel)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)

                HStack(spacing: 12) {
                    Label("\(MoodState(rawValue: state.mood)?.displayName ?? state.mood)", systemImage: "circle.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(Color(hex: state.moodColorHex))

                    if state.interruptions > 0 {
                        Label("\(state.interruptions)", systemImage: "hand.raised.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(.orange)
                    }
                }
            }

            Spacer()

            // Garden mini-preview
            Image(systemName: "leaf.fill")
                .font(.system(size: 28))
                .foregroundStyle(state.progressColor.opacity(0.8))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }
}

// Lock Screen View
struct MindGardenLockScreenView: View {
    let context: ActivityViewContext<MindGardenActivityAttributes>

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.2), lineWidth: 4)
                Circle()
                    .trim(from: 0, to: context.state.focusProgress)
                    .stroke(context.state.progressColor, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Image(systemName: "leaf.fill")
                    .foregroundStyle(context.state.progressColor)
            }
            .frame(width: 44, height: 44)

            VStack(alignment: .leading, spacing: 2) {
                Text(context.state.sessionLabel)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                Text(context.state.formattedTime + " remaining")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.7))
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text("\(Int(context.state.focusProgress * 100))%")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(context.state.progressColor)
                Text("complete")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.5))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}
#endif
