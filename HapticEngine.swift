// MindGarden — HapticEngine.swift (iOS)
// CoreHaptics-powered haptic feedback system with precise mood patterns

#if os(iOS)
import CoreHaptics
import UIKit

public final class HapticEngine {
    public static let shared = HapticEngine()

    private var engine: CHHapticEngine?
    private var supportsHaptics: Bool = false
    private var lastIntensityValue: Double = 0

    private init() {
        supportsHaptics = CHHapticEngine.capabilitiesForHardware().supportsHaptics
        setupEngine()
    }

    private func setupEngine() {
        guard supportsHaptics else { return }
        do {
            engine = try CHHapticEngine()
            engine?.isAutoShutdownEnabled = true
            engine?.stoppedHandler = { [weak self] reason in
                if reason != .engineDestroyed {
                    self?.setupEngine()
                }
            }
            try engine?.start()
        } catch {
            print("[HapticEngine] Failed to start: \(error)")
        }
    }

    // MARK: - Pattern Playback

    public func play(_ pattern: HapticPattern) {
        switch pattern {
        case .gentle:  playGentleRipple()
        case .medium:  playMediumPulse()
        case .urgent:  playUrgentBurst()
        case .intense: playIntenseStorm()
        }
    }

    /// Continuous feedback for slider drag
    public func playIntensity(_ value: Double) {
        guard supportsHaptics, abs(value - lastIntensityValue) > 0.02 else { return }
        lastIntensityValue = value

        let intensity = CHHapticEventParameter(
            parameterID: .hapticIntensity,
            value: Float(value * 0.6 + 0.2)
        )
        let sharpness = CHHapticEventParameter(
            parameterID: .hapticSharpness,
            value: Float(value * 0.5 + 0.3)
        )
        let event = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [intensity, sharpness],
            relativeTime: 0
        )
        playEvents([event])
    }

    // MARK: - Private Pattern Builders

    private func playGentleRipple() {
        let events: [CHHapticEvent] = [
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.4),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.2)
                ],
                relativeTime: 0
            ),
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.25),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.1)
                ],
                relativeTime: 0.15
            )
        ]
        playEvents(events)
    }

    private func playMediumPulse() {
        let event = CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.6),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5)
            ],
            relativeTime: 0,
            duration: 0.2
        )
        playEvents([event])
    }

    private func playUrgentBurst() {
        var events: [CHHapticEvent] = []
        for i in 0..<3 {
            let t = Double(i) * 0.1
            events.append(CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: Float(0.8 - Double(i) * 0.15)),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.7)
                ],
                relativeTime: t
            ))
        }
        playEvents(events)
    }

    private func playIntenseStorm() {
        // A rolling storm pattern
        var events: [CHHapticEvent] = []
        let rumble = CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.9),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.3)
            ],
            relativeTime: 0,
            duration: 0.4
        )
        let strike = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.9)
            ],
            relativeTime: 0.5
        )
        events = [rumble, strike]
        playEvents(events)
    }

    private func playEvents(_ events: [CHHapticEvent]) {
        guard supportsHaptics, let engine else { return }
        do {
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            // Fallback to UIKit haptics
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        }
    }

    // MARK: - Breathing Haptic (for Focus sessions)

    public func startBreathingPattern(inhaleSeconds: Double, exhaleSeconds: Double) {
        guard supportsHaptics else { return }
        // Gentle swell on inhale, gentle release on exhale
        let inhale = CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.3),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.1)
            ],
            relativeTime: 0,
            duration: inhaleSeconds
        )
        let exhale = CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.15),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.05)
            ],
            relativeTime: inhaleSeconds + 0.1,
            duration: exhaleSeconds
        )
        playEvents([inhale, exhale])
    }
}
#endif

// MARK: - Non-iOS stub

#if os(macOS) || os(watchOS)
public final class HapticEngine {
    public static let shared = HapticEngine()
    private init() {}
    public func play(_ pattern: HapticPattern) {
        #if os(watchOS)
        WKInterfaceDevice.current().play(.click)
        #endif
    }
    public func playIntensity(_ value: Double) {}
    public func startBreathingPattern(inhaleSeconds: Double, exhaleSeconds: Double) {}
}
#endif
