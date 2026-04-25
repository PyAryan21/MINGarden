// MindGarden — Supporting iOS Views
// InsightsView, FocusView, JournalView

import SwiftUI
import Charts

// MARK: - Insights View

struct InsightsView: View {
    @EnvironmentObject var viewModel: EcosystemViewModel
    @State private var selectedTimeRange: TimeRange = .week

    enum TimeRange: String, CaseIterable { case week = "7D"; case month = "30D"; case year = "1Y" }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Balance score hero
                    BalanceHeroCard()

                    // Mood chart
                    MoodHistoryChart(timeRange: selectedTimeRange)

                    // Insight cards
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Garden Insights")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .padding(.horizontal, 20)

                        ForEach(viewModel.insights.prefix(8)) { insight in
                            InsightCard(insight: insight)
                                .onTapGesture { viewModel.markInsightRead(insight) }
                        }
                    }
                }
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
            .navigationTitle("Insights")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Picker("Range", selection: $selectedTimeRange) {
                        ForEach(TimeRange.allCases, id: \.self) { range in
                            Text(range.rawValue).tag(range)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 150)
                }
            }
        }
    }
}

struct BalanceHeroCard: View {
    @EnvironmentObject var viewModel: EcosystemViewModel

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(LinearGradient(
                    colors: [Color(hex: "#1a2a4a"), Color(hex: "#2d4070")],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                ))

            HStack(spacing: 20) {
                // Ring
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.1), lineWidth: 10)
                        .frame(width: 90, height: 90)
                    Circle()
                        .trim(from: 0, to: viewModel.state.balanceIndex)
                        .stroke(
                            LinearGradient(colors: [Color(hex: "#6BCB77"), Color(hex: "#87CEEB")],
                                          startPoint: .topLeading, endPoint: .bottomTrailing),
                            style: StrokeStyle(lineWidth: 10, lineCap: .round)
                        )
                        .frame(width: 90, height: 90)
                        .rotationEffect(.degrees(-90))
                        .animation(.spring(response: 1.2, dampingFraction: 0.8), value: viewModel.state.balanceIndex)
                    VStack(spacing: 0) {
                        Text("\(viewModel.balancePercentage)")
                            .font(.system(size: 26, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        Text("/ 100")
                            .font(.system(size: 11))
                            .foregroundStyle(.white.opacity(0.5))
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Balance Index")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.7))
                    Text(balanceDescription)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)

                    HStack(spacing: 12) {
                        MiniStat(label: "Streak", value: "\(viewModel.state.streakDays)d", icon: "flame.fill")
                        MiniStat(label: "Sessions", value: "\(viewModel.state.totalSessions)", icon: "timer")
                    }
                }
                Spacer()
            }
            .padding(20)
        }
        .padding(.horizontal, 20)
    }

    private var balanceDescription: String {
        switch viewModel.state.balanceIndex {
        case 0.8...: return "Thriving 🌱"
        case 0.6...: return "Balanced 🍃"
        case 0.4...: return "Recovering 🌤"
        default:     return "Needs care 🌧"
        }
    }
}

struct MiniStat: View {
    let label: String
    let value: String
    let icon: String

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.white.opacity(0.6))
            Text(value)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(.white.opacity(0.5))
        }
    }
}

// MARK: - Mood History Chart

struct MoodHistoryChart: View {
    let timeRange: InsightsView.TimeRange
    @EnvironmentObject var viewModel: EcosystemViewModel

    private var chartData: [(date: Date, value: Double)] {
        let log = PersistenceService.shared.loadMoodLog()
        let days: Int
        switch timeRange {
        case .week:  days = 7
        case .month: days = 30
        case .year:  days = 365
        }
        let cutoff = Calendar.current.date(byAdding: .day, value: -days, to: Date())!
        return log
            .filter { $0.timestamp > cutoff }
            .map { ($0.timestamp, 1.0 - $0.mood.environmentIntensity) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Calm Index Over Time")
                .font(.system(size: 16, weight: .semibold))
                .padding(.horizontal, 20)

            if chartData.isEmpty {
                Text("Log moods to see your chart here")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .frame(height: 140)
            } else {
                Chart(chartData, id: \.date) { point in
                    AreaMark(
                        x: .value("Date", point.date),
                        y: .value("Calm", point.value)
                    )
                    .foregroundStyle(
                        LinearGradient(colors: [Color(hex: "#6BCB77").opacity(0.5), .clear],
                                      startPoint: .top, endPoint: .bottom)
                    )

                    LineMark(
                        x: .value("Date", point.date),
                        y: .value("Calm", point.value)
                    )
                    .foregroundStyle(Color(hex: "#6BCB77"))
                    .lineStyle(StrokeStyle(lineWidth: 2))
                }
                .chartYScale(domain: 0...1)
                .frame(height: 140)
                .padding(.horizontal, 20)
            }
        }
    }
}

// MARK: - Insight Card

struct InsightCard: View {
    let insight: GardenInsight

    var categoryIcon: String {
        switch insight.category {
        case .pattern:     return "chart.line.uptrend.xyaxis"
        case .achievement: return "star.fill"
        case .suggestion:  return "lightbulb.fill"
        case .milestone:   return "flag.fill"
        case .warning:     return "heart.fill"
        }
    }

    var categoryColor: Color {
        switch insight.category {
        case .pattern:     return Color(hex: "#87CEEB")
        case .achievement: return Color(hex: "#FFD93D")
        case .suggestion:  return Color(hex: "#9B59B6")
        case .milestone:   return Color(hex: "#6BCB77")
        case .warning:     return Color(hex: "#FF6B6B")
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(categoryColor.opacity(0.15))
                    .frame(width: 40, height: 40)
                Image(systemName: categoryIcon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(categoryColor)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(insight.category.rawValue)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(categoryColor)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(categoryColor.opacity(0.12)))

                    Spacer()

                    if !insight.isRead {
                        Circle()
                            .fill(categoryColor)
                            .frame(width: 6, height: 6)
                    }
                }

                Text(insight.title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.primary)

                Text(insight.body)
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(.background)
                .shadow(color: .black.opacity(0.05), radius: 8, y: 2)
        )
        .padding(.horizontal, 20)
        .opacity(insight.isRead ? 0.7 : 1.0)
    }
}

// MARK: - Focus View

struct FocusView: View {
    @EnvironmentObject var viewModel: EcosystemViewModel
    @State private var selectedDuration: Int = 25
    @State private var showBreathingGuide: Bool = false

    private let durations = [5, 10, 15, 25, 45, 60, 90]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    if viewModel.isInFocusSession {
                        ActiveFocusCard()
                    } else {
                        FocusSetupView(selectedDuration: $selectedDuration, durations: durations)
                    }

                    // Breathing section
                    BreathingSection(isShowing: $showBreathingGuide)

                    // Recent sessions
                    RecentSessionsView()
                }
                .padding(.top, 16)
                .padding(.bottom, 40)
            }
            .navigationTitle("Focus")
            .navigationBarTitleDisplayMode(.large)
        }
    }
}

struct FocusSetupView: View {
    @Binding var selectedDuration: Int
    let durations: [Int]
    @EnvironmentObject var viewModel: EcosystemViewModel

    var body: some View {
        VStack(spacing: 20) {
            // Duration picker
            VStack(alignment: .leading, spacing: 12) {
                Text("Session Length")
                    .font(.system(size: 16, weight: .semibold))
                    .padding(.horizontal, 20)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(durations, id: \.self) { duration in
                            DurationChip(
                                minutes: duration,
                                isSelected: selectedDuration == duration
                            )
                            .onTapGesture {
                                selectedDuration = duration
                                HapticEngine.shared.play(.gentle)
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                }
            }

            // Start button
            Button {
                viewModel.startFocusSession(minutes: selectedDuration)
                HapticEngine.shared.play(.medium)
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "play.fill")
                    Text("Begin \(selectedDuration)-Minute Session")
                        .font(.system(size: 16, weight: .semibold))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background(
                    RoundedRectangle(cornerRadius: 18)
                        .fill(LinearGradient(
                            colors: [Color(hex: "#2D6A4F"), Color(hex: "#52734D")],
                            startPoint: .leading, endPoint: .trailing
                        ))
                )
                .foregroundStyle(.white)
            }
            .padding(.horizontal, 20)
        }
    }
}

struct DurationChip: View {
    let minutes: Int
    let isSelected: Bool

    var body: some View {
        VStack(spacing: 2) {
            Text("\(minutes)")
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(isSelected ? .white : .primary)
            Text("min")
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(isSelected ? .white.opacity(0.8) : .secondary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(isSelected ? Color(hex: "#2D6A4F") : Color.secondary.opacity(0.1))
        )
        .scaleEffect(isSelected ? 1.05 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isSelected)
    }
}

struct ActiveFocusCard: View {
    @EnvironmentObject var viewModel: EcosystemViewModel

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24)
                .fill(LinearGradient(
                    colors: [Color(hex: "#1a2a1a"), Color(hex: "#2d4030")],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                ))

            VStack(spacing: 20) {
                Text("In Flow")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.6))

                // Large progress ring
                ZStack {
                    Circle()
                        .stroke(.white.opacity(0.1), lineWidth: 14)
                        .frame(width: 160, height: 160)
                    Circle()
                        .trim(from: 0, to: viewModel.focusProgress)
                        .stroke(
                            LinearGradient(
                                colors: [Color(hex: "#6BCB77"), Color(hex: "#87CEEB")],
                                startPoint: .topLeading, endPoint: .bottomTrailing
                            ),
                            style: StrokeStyle(lineWidth: 14, lineCap: .round)
                        )
                        .frame(width: 160, height: 160)
                        .rotationEffect(.degrees(-90))
                        .animation(.linear(duration: 1.0), value: viewModel.focusProgress)

                    VStack(spacing: 4) {
                        Text(viewModel.formattedFocusTime)
                            .font(.system(size: 36, weight: .bold, design: .monospaced))
                            .foregroundStyle(.white)
                        Text("remaining")
                            .font(.system(size: 12))
                            .foregroundStyle(.white.opacity(0.5))
                    }
                }

                HStack(spacing: 16) {
                    Button {
                        viewModel.recordInterruption()
                        HapticEngine.shared.play(.urgent)
                    } label: {
                        Label("Interrupted", systemImage: "hand.raised.fill")
                            .font(.system(size: 13, weight: .semibold))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(Capsule().fill(.white.opacity(0.1)))
                            .foregroundStyle(.orange)
                    }
                    .buttonStyle(.plain)

                    Button {
                        viewModel.endFocusSession(moodAfter: viewModel.selectedMood)
                        HapticEngine.shared.play(.intense)
                    } label: {
                        Text("End Session")
                            .font(.system(size: 13, weight: .semibold))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(Capsule().fill(.white.opacity(0.15)))
                            .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(28)
        }
        .padding(.horizontal, 20)
    }
}

struct BreathingSection: View {
    @Binding var isShowing: Bool
    @State private var breathScale: CGFloat = 0.7
    @State private var phase: String = "Inhale"
    @State private var isActive: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Quick Breathe")
                .font(.system(size: 16, weight: .semibold))
                .padding(.horizontal, 20)

            ZStack {
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color(hex: "#0a1628").opacity(0.8))
                    .frame(height: 120)

                HStack(spacing: 20) {
                    ZStack {
                        Circle()
                            .fill(Color(hex: "#87CEEB").opacity(0.2))
                            .frame(width: 70, height: 70)
                            .scaleEffect(breathScale)
                        Circle()
                            .stroke(Color(hex: "#87CEEB"), lineWidth: 2)
                            .frame(width: 70, height: 70)
                            .scaleEffect(breathScale)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text(isActive ? phase : "4-7-8 Breathing")
                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white)
                        Text(isActive ? "Follow the circle" : "Calm your nervous system")
                            .font(.system(size: 12))
                            .foregroundStyle(.white.opacity(0.6))

                        Button(isActive ? "Stop" : "Begin") {
                            isActive.toggle()
                            if isActive { startBreathing() }
                        }
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color(hex: "#87CEEB"))
                    }

                    Spacer()
                }
                .padding(.horizontal, 20)
            }
            .padding(.horizontal, 20)
        }
    }

    private func startBreathing() {
        // 4-7-8 pattern
        phase = "Inhale"
        withAnimation(.easeInOut(duration: 4)) { breathScale = 1.0 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
            guard isActive else { return }
            phase = "Hold"
            DispatchQueue.main.asyncAfter(deadline: .now() + 7) {
                guard isActive else { return }
                phase = "Exhale"
                withAnimation(.easeInOut(duration: 8)) { breathScale = 0.7 }
                DispatchQueue.main.asyncAfter(deadline: .now() + 8) {
                    guard isActive else { return }
                    startBreathing()
                }
            }
        }
    }
}

struct RecentSessionsView: View {
    private var sessions: [FocusSession] {
        Array(PersistenceService.shared.loadFocusSessions().suffix(5).reversed())
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recent Sessions")
                .font(.system(size: 16, weight: .semibold))
                .padding(.horizontal, 20)

            if sessions.isEmpty {
                Text("No sessions yet — start your first!")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 20)
            } else {
                ForEach(sessions) { session in
                    SessionRow(session: session)
                }
            }
        }
    }
}

struct SessionRow: View {
    let session: FocusSession

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(session.completionRatio >= 0.9
                          ? Color(hex: "#6BCB77").opacity(0.15)
                          : Color.secondary.opacity(0.1))
                    .frame(width: 44, height: 44)
                Text("\(Int(session.completionRatio * 100))%")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(session.completionRatio >= 0.9 ? Color(hex: "#6BCB77") : .secondary)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("\(Int(session.targetDuration / 60)) min session")
                    .font(.system(size: 14, weight: .semibold))
                HStack(spacing: 8) {
                    Text(session.startTime.formatted(date: .abbreviated, time: .shortened))
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                    if session.interruptions > 0 {
                        Label("\(session.interruptions)", systemImage: "hand.raised.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(.orange)
                    }
                }
            }

            Spacer()

            // Mood change
            if let after = session.moodAfter {
                HStack(spacing: 4) {
                    Circle()
                        .fill(Color(hex: session.moodBefore.colorHex))
                        .frame(width: 8, height: 8)
                    Image(systemName: "arrow.right")
                        .font(.system(size: 8))
                        .foregroundStyle(.secondary)
                    Circle()
                        .fill(Color(hex: after.colorHex))
                        .frame(width: 8, height: 8)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 14).fill(.background))
        .padding(.horizontal, 20)
    }
}

// MARK: - Journal View

struct JournalView: View {
    @EnvironmentObject var viewModel: EcosystemViewModel
    private var log: [MoodLogEntry] {
        PersistenceService.shared.loadMoodLog().reversed()
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(groupedLog, id: \.key) { group in
                    Section(header: Text(group.key)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.secondary)) {
                        ForEach(group.entries) { entry in
                            JournalEntryRow(entry: entry)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Journal")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private var groupedLog: [(key: String, entries: [MoodLogEntry])] {
        let calendar = Calendar.current
        var groups: [String: [MoodLogEntry]] = [:]
        for entry in log {
            let key = calendar.isDateInToday(entry.timestamp) ? "Today"
                    : calendar.isDateInYesterday(entry.timestamp) ? "Yesterday"
                    : entry.timestamp.formatted(.dateTime.weekday(.wide).month().day())
            groups[key, default: []].append(entry)
        }
        return groups.sorted { a, b in
            let dateA = groups[a.key]?.first?.timestamp ?? Date.distantPast
            let dateB = groups[b.key]?.first?.timestamp ?? Date.distantPast
            return dateA > dateB
        }.map { (key: $0.key, entries: $0.value) }
    }
}

struct JournalEntryRow: View {
    let entry: MoodLogEntry

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color(hex: entry.mood.colorHex).opacity(0.2))
                    .frame(width: 40, height: 40)
                Circle()
                    .fill(Color(hex: entry.mood.colorHex))
                    .frame(width: 14, height: 14)
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(entry.mood.displayName)
                        .font(.system(size: 14, weight: .semibold))
                    Text("·")
                        .foregroundStyle(.secondary)
                    Text(entry.source.rawValue)
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                Text(entry.timestamp.formatted(.dateTime.hour().minute()))
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            // Intensity bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.secondary.opacity(0.15)).frame(height: 4)
                    Capsule()
                        .fill(Color(hex: entry.mood.colorHex))
                        .frame(width: geo.size.width * entry.intensity, height: 4)
                }
            }
            .frame(width: 50, height: 4)
        }
        .padding(.vertical, 4)
    }
}
