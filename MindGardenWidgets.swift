// MindGarden — WidgetExtension.swift
// WidgetKit home screen, lock screen, and StandBy mode widgets

import WidgetKit
import SwiftUI

// MARK: - Widget Provider

struct MindGardenProvider: TimelineProvider {
    func placeholder(in context: Context) -> MindGardenEntry {
        MindGardenEntry(date: Date(), cache: WidgetStateCache())
    }

    func getSnapshot(in context: Context, completion: @escaping (MindGardenEntry) -> Void) {
        completion(MindGardenEntry(date: Date(), cache: PersistenceService.shared.loadWidgetCache()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<MindGardenEntry>) -> Void) {
        let cache = PersistenceService.shared.loadWidgetCache()
        let entry = MindGardenEntry(date: Date(), cache: cache)
        // Reload every 15 minutes
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 15, to: Date())!
        let timeline = Timeline(entries: [entry], policy: .after(nextUpdate))
        completion(timeline)
    }
}

struct MindGardenEntry: TimelineEntry {
    let date: Date
    let cache: WidgetStateCache
}

// MARK: - Widget Bundle

@main
struct MindGardenWidgetBundle: WidgetBundle {
    var body: some Widget {
        MindGardenHomeWidget()
        MindGardenLockWidget()
        MindGardenStandByWidget()
    }
}

// MARK: - Home Screen Widget

struct MindGardenHomeWidget: Widget {
    let kind = "MindGardenHome"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MindGardenProvider()) { entry in
            MindGardenHomeView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("MindGarden")
        .description("Your garden's current mood and balance at a glance.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

struct MindGardenHomeView: View {
    let entry: MindGardenEntry
    @Environment(\.widgetFamily) var family

    var body: some View {
        switch family {
        case .systemSmall:  SmallGardenWidget(cache: entry.cache)
        case .systemMedium: MediumGardenWidget(cache: entry.cache)
        case .systemLarge:  LargeGardenWidget(cache: entry.cache)
        default:            SmallGardenWidget(cache: entry.cache)
        }
    }
}

// MARK: - Small Widget

struct SmallGardenWidget: View {
    let cache: WidgetStateCache

    var body: some View {
        ZStack {
            // Sky
            LinearGradient(
                colors: skyColors(for: cache.mood, weather: cache.weatherState),
                startPoint: .top,
                endPoint: .bottom
            )

            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("🌿")
                        .font(.system(size: 18))
                    Spacer()
                    if cache.streakDays > 0 {
                        HStack(spacing: 2) {
                            Image(systemName: "flame.fill")
                                .font(.system(size: 10))
                                .foregroundStyle(.orange)
                            Text("\(cache.streakDays)")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.top, 14)

                Spacer()

                // Primary plant mini
                if let species = cache.primaryPlantSpecies, let stage = cache.primaryPlantStage {
                    MiniPlantWidget(species: species, stage: stage)
                        .frame(maxWidth: .infinity, alignment: .center)
                }

                Spacer()

                // Bottom info
                VStack(alignment: .leading, spacing: 2) {
                    Text(cache.mood.displayName)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    HStack(spacing: 4) {
                        Text("\(Int(cache.balanceIndex * 100))% balance")
                            .font(.system(size: 10))
                            .foregroundStyle(.white.opacity(0.8))
                    }
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 14)
            }
        }
    }
}

// MARK: - Medium Widget

struct MediumGardenWidget: View {
    let cache: WidgetStateCache

    var body: some View {
        ZStack {
            LinearGradient(
                colors: skyColors(for: cache.mood, weather: cache.weatherState),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            HStack(spacing: 0) {
                // Left: garden mini-scene
                ZStack {
                    VStack {
                        Spacer()
                        if let species = cache.primaryPlantSpecies, let stage = cache.primaryPlantStage {
                            MiniPlantWidget(species: species, stage: stage)
                                .scaleEffect(1.4)
                        }
                        WidgetGroundStrip()
                    }
                }
                .frame(maxWidth: .infinity)

                // Divider
                Rectangle()
                    .fill(.white.opacity(0.2))
                    .frame(width: 1)
                    .padding(.vertical, 14)

                // Right: stats
                VStack(alignment: .leading, spacing: 8) {
                    Text("MindGarden")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.6))

                    VStack(alignment: .leading, spacing: 4) {
                        WidgetStat(label: "Mood", value: cache.mood.displayName,
                                   color: Color(hex: cache.mood.colorHex))
                        WidgetStat(label: "Balance",
                                   value: "\(Int(cache.balanceIndex * 100))%",
                                   color: Color(hex: "#6BCB77"))
                        if cache.streakDays > 0 {
                            WidgetStat(label: "Streak",
                                       value: "\(cache.streakDays) days",
                                       color: .orange)
                        }
                    }
                }
                .padding(.leading, 14)
                .padding(.trailing, 14)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

// MARK: - Large Widget

struct LargeGardenWidget: View {
    let cache: WidgetStateCache

    var body: some View {
        ZStack {
            LinearGradient(
                colors: skyColors(for: cache.mood, weather: cache.weatherState),
                startPoint: .top,
                endPoint: .bottom
            )

            VStack(spacing: 0) {
                // Header
                HStack {
                    Text("🌿 MindGarden")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Spacer()
                    Text(cache.lastUpdated, style: .relative)
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.5))
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)

                Spacer()

                // Garden scene
                ZStack {
                    if let species = cache.primaryPlantSpecies, let stage = cache.primaryPlantStage {
                        MiniPlantWidget(species: species, stage: stage)
                            .scaleEffect(2.0)
                            .offset(y: 10)
                    }
                    // Mini plants
                    HStack(spacing: 0) {
                        ForEach(0..<3) { i in
                            MiniPlantWidget(species: .lavender, stage: .mature)
                                .scaleEffect(0.7)
                                .offset(x: CGFloat(i * 30 - 30))
                        }
                    }
                    .offset(y: 15)
                }

                WidgetGroundStrip()
                    .frame(height: 20)

                // Stats grid
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    LargeWidgetStat(icon: "face.smiling", label: "Mood", value: cache.mood.displayName,
                                    color: Color(hex: cache.mood.colorHex))
                    LargeWidgetStat(icon: "leaf.fill", label: "Balance",
                                    value: "\(Int(cache.balanceIndex * 100))%",
                                    color: Color(hex: "#6BCB77"))
                    LargeWidgetStat(icon: "flame.fill", label: "Streak",
                                    value: "\(cache.streakDays) days", color: .orange)
                    LargeWidgetStat(icon: "clock.fill", label: "Updated",
                                    value: cache.lastUpdated.formatted(date: .omitted, time: .shortened),
                                    color: .white.opacity(0.6))
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 16)
            }
        }
    }
}

// MARK: - Lock Screen Widget

struct MindGardenLockWidget: Widget {
    let kind = "MindGardenLock"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MindGardenProvider()) { entry in
            MindGardenLockView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("MindGarden Lock")
        .description("Mood and balance on your lock screen.")
        .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct MindGardenLockView: View {
    let entry: MindGardenEntry
    @Environment(\.widgetFamily) var family

    var body: some View {
        switch family {
        case .accessoryCircular:
            ZStack {
                Circle()
                    .trim(from: 0, to: entry.cache.balanceIndex)
                    .stroke(.white, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Image(systemName: "leaf.fill")
                    .font(.system(size: 14, weight: .semibold))
            }

        case .accessoryRectangular:
            HStack(spacing: 8) {
                Image(systemName: "leaf.fill")
                    .font(.system(size: 14))
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.cache.mood.displayName)
                        .font(.system(size: 13, weight: .semibold))
                    Text("Balance \(Int(entry.cache.balanceIndex * 100))% · \(entry.cache.streakDays)d streak")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
            }

        case .accessoryInline:
            Label("\(entry.cache.mood.displayName) · \(Int(entry.cache.balanceIndex * 100))%",
                  systemImage: "leaf.fill")

        default:
            EmptyView()
        }
    }
}

// MARK: - StandBy Widget (iOS 17+)

struct MindGardenStandByWidget: Widget {
    let kind = "MindGardenStandBy"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MindGardenProvider()) { entry in
            MindGardenStandByView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("MindGarden StandBy")
        .description("Your garden in StandBy mode.")
        .supportedFamilies([.systemSmall])
    }
}

struct MindGardenStandByView: View {
    let entry: MindGardenEntry

    var body: some View {
        ZStack {
            // Dark cinematic background for night StandBy
            LinearGradient(
                colors: [Color(hex: "#0a0e1a"), Color(hex: "#141d35")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Stars
            StandByStarField()
                .allowsHitTesting(false)

            VStack(spacing: 12) {
                // Glowing leaf
                ZStack {
                    Circle()
                        .fill(Color(hex: entry.cache.mood.colorHex).opacity(0.2))
                        .frame(width: 70, height: 70)
                        .blur(radius: 15)
                    Image(systemName: "leaf.fill")
                        .font(.system(size: 32, weight: .semibold))
                        .foregroundStyle(Color(hex: entry.cache.mood.colorHex))
                        .shadow(color: Color(hex: entry.cache.mood.colorHex).opacity(0.8), radius: 10)
                }

                VStack(spacing: 4) {
                    Text(entry.cache.mood.displayName)
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text("\(Int(entry.cache.balanceIndex * 100))% balance")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color(hex: entry.cache.mood.colorHex).opacity(0.8))
                }

                if entry.cache.streakDays > 0 {
                    HStack(spacing: 3) {
                        Image(systemName: "flame.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(.orange)
                        Text("\(entry.cache.streakDays) day streak")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.6))
                    }
                }
            }
        }
    }
}

struct StandByStarField: View {
    var body: some View {
        Canvas { context, size in
            for i in 0..<40 {
                let x = CGFloat(i) * 17.3 + CGFloat(i * i % 7) * 13
                let y = CGFloat(i) * 11.7 + CGFloat(i * i % 11) * 9
                let r = CGFloat.random(in: 0.5...1.5)
                context.fill(
                    Path(ellipseIn: CGRect(x: x.truncatingRemainder(dividingBy: size.width),
                                           y: y.truncatingRemainder(dividingBy: size.height),
                                           width: r, height: r)),
                    with: .color(.white.opacity(Double.random(in: 0.3...0.8)))
                )
            }
        }
    }
}

// MARK: - Shared Widget Subviews

struct MiniPlantWidget: View {
    let species: PlantSpecies
    let stage: GrowthStage

    var body: some View {
        switch species {
        case .oak:       OakView(stage: stage, health: 1.0).frame(width: 40, height: 50)
        case .lavender:  LavenderView(stage: stage, bloom: 0.8).frame(width: 30, height: 35)
        case .sunflower: SunflowerView(stage: stage, bloom: 0.9).frame(width: 25, height: 50)
        default:         OakView(stage: stage, health: 1.0).frame(width: 40, height: 50)
        }
    }
}

struct WidgetGroundStrip: View {
    var body: some View {
        Rectangle()
            .fill(Color(hex: "#5C4033"))
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(Color(hex: "#4A7856").opacity(0.8))
                    .frame(height: 4)
            }
    }
}

struct WidgetStat: View {
    let label: String
    let value: String
    let color: Color

    var body: some View {
        HStack(spacing: 4) {
            Text(label + ":")
                .font(.system(size: 10))
                .foregroundStyle(.white.opacity(0.6))
            Text(value)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(color)
        }
    }
}

struct LargeWidgetStat: View {
    let icon: String
    let label: String
    let value: String
    let color: Color

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 18)
            VStack(alignment: .leading, spacing: 1) {
                Text(label)
                    .font(.system(size: 9))
                    .foregroundStyle(.white.opacity(0.5))
                Text(value)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
            }
            Spacer()
        }
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 8).fill(.white.opacity(0.1)))
    }
}

// MARK: - Shared Sky Color Helper

private func skyColors(for mood: MoodState, weather: WeatherState) -> [Color] {
    if weather.rainIntensity > 0.6 {
        return [Color(hex: "#1a1a2e"), Color(hex: "#2d3561")]
    } else if weather.cloudCoverage > 0.6 {
        return [Color(hex: "#4a5568"), Color(hex: "#718096")]
    } else if mood == .joyful || mood == .serene {
        return [Color(hex: "#5B9BD5"), Color(hex: "#C8E6FF")]
    } else {
        return [Color(hex: "#4a7ba4"), Color(hex: "#87CEEB")]
    }
}
