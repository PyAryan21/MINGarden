// MindGarden — watchOS App
// "Your Mind in Miniature" — purposeful Watch experience

import SwiftUI
import WatchKit
import WatchConnectivity
import HealthKit

// MARK: - Watch App Entry

@main
struct MindGardenWatchApp: App {
    @StateObject private var watchModel = WatchEcosystemModel()

    var body: some Scene {
        WindowGroup {
            WatchRootView()
                .environmentObject(watchModel)
        }
    }
}

// MARK: - Watch Root Navigation

struct WatchRootView: View {
    @EnvironmentObject var model: WatchEcosystemModel
    @State private var page: WatchPage = .garden

    var body: some View {
        TabView(selection: $page) {
            MicroGardenView()
                .tag(WatchPage.garden)

            WatchMoodView()
                .tag(WatchPage.mood)

            WatchBreathView()
                .tag(WatchPage.breath)

            WatchStatsView()
                .tag(WatchPage.stats)
        }
        .tabViewStyle(.page)
        .onAppear { model.requestHealthKitAuth() }
    }
}

enum WatchPage { case garden, mood, breath, stats }

// MARK: - Micro Garden View

struct MicroGardenView: View {
    @EnvironmentObject var model: WatchEcosystemModel
    @State private var particleAngle: Double = 0
    @State private var treeScale: CGFloat = 1.0

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Sky
                Circle()
                    .fill(LinearGradient(
                        colors: model.skyColors,
                        startPoint: .top,
                        endPoint: .bottom
                    ))
                    .ignoresSafeArea()

                // Circular garden boundary
                Circle()
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
                    .frame(width: geo.size.width * 0.9)

                // Rain particles (if stormy)
                if model.stressLevel > 0.4 {
                    ForEach(0..<Int(model.stressLevel * 20), id: \.self) { i in
                        RainDrop(index: i, intensity: model.stressLevel)
                    }
                }

                // Micro tree (central plant)
                WatchTreeView(
                    growthStage: model.primaryPlantStage,
                    mood: model.currentMood,
                    health: model.plantHealth
                )
                .scaleEffect(treeScale)
                .offset(y: 8)

                // Mood indicator ring
                Circle()
                    .trim(from: 0, to: model.balanceIndex)
                    .stroke(
                        Color(hex: model.currentMood.colorHex),
                        style: StrokeStyle(lineWidth: 3, lineCap: .round)
                    )
                    .frame(width: geo.size.width * 0.88)
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut(duration: 1.5), value: model.balanceIndex)

                // Bottom info
                VStack {
                    Spacer()
                    HStack {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(model.currentMood.displayName)
                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                                .foregroundStyle(Color(hex: model.currentMood.colorHex))
                            Text("\(model.streakDays)d streak")
                                .font(.system(size: 9))
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if let hr = model.currentHeartRate {
                            HStack(spacing: 2) {
                                Image(systemName: "heart.fill")
                                    .font(.system(size: 9))
                                    .foregroundStyle(.red)
                                Text("\(Int(hr))")
                                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                            }
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.bottom, 4)
                }
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true)) {
                treeScale = 1.03
            }
        }
    }
}

// MARK: - Watch Tree

struct WatchTreeView: View {
    let growthStage: GrowthStage
    let mood: MoodState
    let health: Double

    var treeSize: CGFloat { 20 + CGFloat(growthStage.rawValue) * 8 }

    var body: some View {
        ZStack {
            // Trunk
            RoundedRectangle(cornerRadius: 2)
                .fill(Color(hex: "#8B6914"))
                .frame(width: max(3, treeSize * 0.12), height: treeSize * 0.5)
                .offset(y: treeSize * 0.25)

            // Canopy
            ForEach(0..<min(growthStage.rawValue + 1, 3), id: \.self) { layer in
                Circle()
                    .fill(Color(hex: health > 0.5 ? "#2D6A4F" : "#4A7856").opacity(health))
                    .frame(width: treeSize - CGFloat(layer * 5), height: (treeSize - CGFloat(layer * 5)) * 0.8)
                    .offset(y: -CGFloat(layer * 5))
            }

            // Bloom dots for happy moods
            if mood == .joyful || mood == .serene, growthStage >= .mature {
                ForEach(0..<6, id: \.self) { i in
                    Circle()
                        .fill(Color(hex: mood.colorHex))
                        .frame(width: 4, height: 4)
                        .offset(
                            x: cos(Double(i) * .pi / 3) * treeSize * 0.4,
                            y: sin(Double(i) * .pi / 3) * treeSize * 0.3 - treeSize * 0.1
                        )
                }
            }
        }
    }
}

// MARK: - Rain Drop for Watch

struct RainDrop: View {
    let index: Int
    let intensity: Double
    @State private var yOffset: CGFloat = -60

    var body: some View {
        RoundedRectangle(cornerRadius: 1)
            .fill(Color.white.opacity(0.3))
            .frame(width: 1, height: 5)
            .offset(x: CGFloat(index * 7 - 60), y: yOffset)
            .onAppear {
                withAnimation(.linear(duration: 0.8 + Double(index % 3) * 0.2).repeatForever(autoreverses: false)) {
                    yOffset = 80
                }
            }
    }
}

// MARK: - Watch Mood Picker

struct WatchMoodView: View {
    @EnvironmentObject var model: WatchEcosystemModel
    @State private var crownValue: Double = 0.5
    @State private var selectedIndex: Int = 2

    private let moods = MoodState.allCases

    var body: some View {
        VStack(spacing: 8) {
            Text("Feeling")
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(.secondary)

            // Selected mood display
            ZStack {
                Circle()
                    .fill(Color(hex: moods[selectedIndex].colorHex).opacity(0.25))
                    .frame(width: 56, height: 56)
                Text(moodEmoji(moods[selectedIndex]))
                    .font(.system(size: 28))
            }

            Text(moods[selectedIndex].displayName)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(Color(hex: moods[selectedIndex].colorHex))

            // Intensity via crown
            HStack(spacing: 4) {
                Image(systemName: "minus")
                    .font(.system(size: 9))
                    .foregroundStyle(.secondary)
                Capsule()
                    .fill(Color(hex: moods[selectedIndex].colorHex).opacity(0.3))
                    .overlay(
                        Capsule()
                            .fill(Color(hex: moods[selectedIndex].colorHex))
                            .scaleEffect(x: crownValue, anchor: .leading)
                    )
                    .frame(height: 6)
                Image(systemName: "plus")
                    .font(.system(size: 9))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 4)

            Button("Send to Garden") {
                model.sendMoodToPhone(mood: moods[selectedIndex], intensity: crownValue)
                WKInterfaceDevice.current().play(.success)
            }
            .font(.system(size: 13, weight: .semibold))
            .buttonStyle(.borderedProminent)
            .tint(Color(hex: moods[selectedIndex].colorHex))
        }
        .padding()
        .focusable()
        .digitalCrownRotation(
            $crownValue,
            from: 0.0,
            through: 1.0,
            by: 0.05,
            sensitivity: .medium,
            isContinuous: false,
            isHapticFeedbackEnabled: true
        )
        .gesture(
            DragGesture()
                .onEnded { value in
                    let newIndex: Int
                    if value.translation.width < -20 {
                        newIndex = min(selectedIndex + 1, moods.count - 1)
                    } else if value.translation.width > 20 {
                        newIndex = max(selectedIndex - 1, 0)
                    } else { return }
                    withAnimation(.spring(response: 0.3)) { selectedIndex = newIndex }
                    WKInterfaceDevice.current().play(.click)
                }
        )
    }

    private func moodEmoji(_ mood: MoodState) -> String {
        switch mood {
        case .serene:      return "🌤"
        case .calm:        return "🍃"
        case .neutral:     return "⚖️"
        case .anxious:     return "⚡️"
        case .overwhelmed: return "🌊"
        case .joyful:      return "☀️"
        case .focused:     return "🎯"
        case .exhausted:   return "🌙"
        }
    }
}

// MARK: - Watch Breathing View

struct WatchBreathView: View {
    @EnvironmentObject var model: WatchEcosystemModel
    @State private var breathPhase: BreathPhase = .idle
    @State private var circleScale: CGFloat = 0.5
    @State private var phaseText: String = "Tap to begin"
    @State private var timer: Timer? = nil
    @State private var cycleCount: Int = 0

    enum BreathPhase { case idle, inhale, hold, exhale }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            // Animated breath circle
            Circle()
                .fill(breathColor.opacity(0.3))
                .frame(width: 100, height: 100)
                .scaleEffect(circleScale * 1.3)
                .blur(radius: 20)

            Circle()
                .stroke(breathColor, lineWidth: 2)
                .frame(width: 100, height: 100)
                .scaleEffect(circleScale)
                .animation(.easeInOut(duration: 4.0), value: circleScale)

            VStack(spacing: 4) {
                Text(phaseText)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(.white)

                if cycleCount > 0 {
                    Text("\(cycleCount) cycles")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .onTapGesture { startBreathing() }
        .onDisappear { stopBreathing() }
    }

    private var breathColor: Color {
        switch breathPhase {
        case .idle:    return .gray
        case .inhale:  return Color(hex: "#87CEEB")
        case .hold:    return Color(hex: "#6BCB77")
        case .exhale:  return Color(hex: "#B8E0D2")
        }
    }

    private func startBreathing() {
        guard breathPhase == .idle else { stopBreathing(); return }
        runCycle()
    }

    private func runCycle() {
        // Inhale — 4 seconds
        breathPhase = .inhale
        phaseText = "Breathe in"
        withAnimation(.easeInOut(duration: 4.0)) { circleScale = 1.0 }
        WKInterfaceDevice.current().play(.start)

        DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
            // Hold — 2 seconds
            breathPhase = .hold
            phaseText = "Hold"
            WKInterfaceDevice.current().play(.click)

            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                // Exhale — 6 seconds
                breathPhase = .exhale
                phaseText = "Breathe out"
                withAnimation(.easeInOut(duration: 6.0)) { circleScale = 0.5 }
                WKInterfaceDevice.current().play(.stop)

                DispatchQueue.main.asyncAfter(deadline: .now() + 6) {
                    cycleCount += 1
                    if cycleCount < 5 {
                        runCycle()  // Next cycle
                    } else {
                        // Done
                        breathPhase = .idle
                        phaseText = "Complete"
                        WKInterfaceDevice.current().play(.success)
                        model.sendBreathComplete()
                        cycleCount = 0
                    }
                }
            }
        }
    }

    private func stopBreathing() {
        timer?.invalidate()
        breathPhase = .idle
        phaseText = "Tap to begin"
        withAnimation { circleScale = 0.5 }
    }
}

// MARK: - Watch Stats View

struct WatchStatsView: View {
    @EnvironmentObject var model: WatchEcosystemModel

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                Text("Your Garden")
                    .font(.system(size: 14, weight: .bold, design: .rounded))

                WatchStatRow(
                    label: "Balance",
                    value: "\(Int(model.balanceIndex * 100))%",
                    icon: "leaf.fill",
                    color: Color(hex: "#6BCB77")
                )
                WatchStatRow(
                    label: "Streak",
                    value: "\(model.streakDays) days",
                    icon: "flame.fill",
                    color: .orange
                )
                WatchStatRow(
                    label: "Sessions",
                    value: "\(model.totalSessions)",
                    icon: "timer",
                    color: Color(hex: "#87CEEB")
                )
                if let hr = model.currentHeartRate {
                    WatchStatRow(
                        label: "Heart Rate",
                        value: "\(Int(hr)) bpm",
                        icon: "heart.fill",
                        color: .red
                    )
                }
            }
            .padding(.horizontal, 8)
        }
    }
}

struct WatchStatRow: View {
    let label: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 13))
                .foregroundStyle(color)
                .frame(width: 20)
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
        }
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 10).fill(.white.opacity(0.08)))
    }
}

// MARK: - Watch Ecosystem Model (Watch-side)

@MainActor
public final class WatchEcosystemModel: NSObject, ObservableObject {
    @Published public var currentMood: MoodState = .neutral
    @Published public var balanceIndex: Double = 0.5
    @Published public var streakDays: Int = 0
    @Published public var totalSessions: Int = 0
    @Published public var stressLevel: Double = 0.3
    @Published public var currentHeartRate: Double? = nil
    @Published public var primaryPlantStage: GrowthStage = .juvenile
    @Published public var plantHealth: Double = 0.8

    private var healthStore: HKHealthStore?
    private let persistence = PersistenceService.shared

    public override init() {
        super.init()
        loadStateFromStorage()
        setupWatchConnectivity()
        startHealthKit()
    }

    private func loadStateFromStorage() {
        let state = persistence.loadState()
        applyState(state)
    }

    private func applyState(_ state: EcosystemState) {
        currentMood = state.mood
        balanceIndex = state.balanceIndex
        streakDays = state.streakDays
        totalSessions = state.totalSessions
        stressLevel = state.stressLevel
        primaryPlantStage = state.activePlants.first?.growthStage ?? .juvenile
        plantHealth = state.activePlants.map(\.health).reduce(0, +) / Double(max(state.activePlants.count, 1))
    }

    // MARK: - Phone Communication

    private func setupWatchConnectivity() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    public func sendMoodToPhone(mood: MoodState, intensity: Double) {
        currentMood = mood
        guard WCSession.default.isReachable else {
            // Save locally and sync when possible
            var state = persistence.loadState()
            state.mood = mood
            state.moodIntensity = intensity
            persistence.saveState(state)
            return
        }

        let message: [String: Any] = [
            WatchMessage.Keys.type: WatchMessage.MessageType.moodUpdate.rawValue,
            WatchMessage.Keys.mood: mood.rawValue,
            WatchMessage.Keys.intensity: intensity,
            WatchMessage.Keys.timestamp: Date().timeIntervalSince1970
        ]
        WCSession.default.sendMessage(message, replyHandler: nil, errorHandler: nil)
    }

    public func sendHeartRateSpike(bpm: Double) {
        guard WCSession.default.isReachable else { return }
        WCSession.default.sendMessage([
            WatchMessage.Keys.type: WatchMessage.MessageType.heartRateSpike.rawValue,
            WatchMessage.Keys.heartRate: bpm
        ], replyHandler: nil, errorHandler: nil)
    }

    public func sendBreathComplete() {
        guard WCSession.default.isReachable else { return }
        WCSession.default.sendMessage([
            WatchMessage.Keys.type: WatchMessage.MessageType.breathComplete.rawValue
        ], replyHandler: nil, errorHandler: nil)
    }

    // MARK: - HealthKit

    public func requestHealthKitAuth() {
        guard HKHealthStore.isHealthDataAvailable() else { return }
        healthStore = HKHealthStore()
        let heartRateType = HKObjectType.quantityType(forIdentifier: .heartRate)!
        healthStore?.requestAuthorization(toShare: nil, read: [heartRateType]) { success, _ in
            if success { self.startHeartRateMonitoring() }
        }
    }

    private func startHealthKit() { requestHealthKitAuth() }

    private func startHeartRateMonitoring() {
        guard let healthStore, let hrType = HKObjectType.quantityType(forIdentifier: .heartRate) else { return }

        let query = HKAnchoredObjectQuery(
            type: hrType,
            predicate: HKQuery.predicateForSamples(withStart: Date().addingTimeInterval(-30), end: nil),
            anchor: nil,
            limit: HKObjectQueryNoLimit
        ) { [weak self] _, samples, _, _, _ in
            self?.processHeartRateSamples(samples)
        }

        query.updateHandler = { [weak self] _, samples, _, _, _ in
            self?.processHeartRateSamples(samples)
        }

        healthStore.execute(query)
    }

    private func processHeartRateSamples(_ samples: [HKSample]?) {
        guard let samples = samples as? [HKQuantitySample], let latest = samples.last else { return }
        let bpm = latest.quantity.doubleValue(for: HKUnit(from: "count/min"))
        DispatchQueue.main.async {
            self.currentHeartRate = bpm
            if bpm > 110 {
                self.sendHeartRateSpike(bpm: bpm)
            }
        }
    }

    var skyColors: [Color] {
        currentMood.environmentIntensity > 0.5
            ? [Color(hex: "#1a1a2e"), Color(hex: "#2d3561")]
            : [Color(hex: "#5B9BD5"), Color(hex: "#C8E6FF")]
    }
}

// MARK: - WCSessionDelegate (Watch side)

extension WatchEcosystemModel: WCSessionDelegate {
    public func session(_ session: WCSession,
                        activationDidCompleteWith state: WCSessionActivationState,
                        error: Error?) {}

    public func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        DispatchQueue.main.async {
            if let data = message["state_data"] as? Data,
               let state = try? JSONDecoder().decode(EcosystemState.self, from: data) {
                self.applyState(state)
                self.persistence.saveState(state)
            }
        }
    }

    public func session(_ session: WCSession,
                        didReceiveApplicationContext applicationContext: [String: Any]) {
        DispatchQueue.main.async {
            if let data = applicationContext["state"] as? Data,
               let state = try? JSONDecoder().decode(EcosystemState.self, from: data) {
                self.applyState(state)
            }
        }
    }
}
