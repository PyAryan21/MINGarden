// MindGarden — MindGardenApp.swift (iOS)
// App entry point — wires all services, manages onboarding gate,
// and adapts layout for iPhone vs iPad.

import SwiftUI

@main
struct MindGardenApp: App {
    @StateObject private var viewModel       = EcosystemViewModel()
    @StateObject private var watchSession    = WatchSessionManager.shared
    @StateObject private var healthService   = HealthKitService.shared
    @StateObject private var liveActivity    = LiveActivityManager.shared
    @StateObject private var themeEngine     = ThemeEngine.shared
    @StateObject private var audioEngine     = AudioEngine.shared
    @StateObject private var a11y            = AccessibilityService.shared

    var body: some Scene {
        WindowGroup {
            OnboardingGate {
                AppRootView()
                    .environmentObject(viewModel)
                    .environmentObject(watchSession)
                    .environmentObject(liveActivity)
                    .environmentObject(themeEngine)
                    .environmentObject(audioEngine)
                    .environmentObject(a11y)
                    .environment(\.gardenTheme, themeEngine.current)
            }
            .onAppear(perform: wireServices)
        }
    }

    // MARK: - Service Wiring

    private func wireServices() {
        // Watch → ViewModel
        watchSession.onMoodReceived = { mood, intensity in
            Task { @MainActor in
                viewModel.updateMoodFromWatch(mood: mood, intensity: intensity)
                audioEngine.updateMix(weather: viewModel.weatherState, mood: mood)
            }
        }
        watchSession.onHeartRateSpike = { bpm in
            Task { @MainActor in viewModel.processHeartRate(bpm) }
        }

        // HealthKit
        healthService.requestAuthorization()
        healthService.onHeartRateUpdate = { bpm in
            Task { @MainActor in viewModel.processHeartRate(bpm) }
        }

        // Initial watch sync + theme
        watchSession.sendStateToWatch(state: viewModel.state)
        themeEngine.applyAutoTheme()
        audioEngine.updateMix(weather: viewModel.weatherState, mood: viewModel.state.mood)
    }
}

// MARK: - App Root (iPhone vs iPad router)

struct AppRootView: View {
    @Environment(\.horizontalSizeClass) var hSizeClass
    @EnvironmentObject var viewModel: EcosystemViewModel
    @EnvironmentObject var audioEngine: AudioEngine
    @EnvironmentObject var themeEngine: ThemeEngine

    var body: some View {
        Group {
            if hSizeClass == .regular {
                iPadRootView()
            } else {
                ContentView()
            }
        }
        .onChange(of: viewModel.weatherState.rainIntensity) { _ in
            audioEngine.updateMix(weather: viewModel.weatherState, mood: viewModel.state.mood)
        }
        .onChange(of: viewModel.state.mood) { newMood in
            themeEngine.adaptToMood(newMood)
            audioEngine.updateMix(weather: viewModel.weatherState, mood: newMood)
        }
    }
}
