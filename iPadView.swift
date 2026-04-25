// MindGarden — iPadView.swift
// iPad-specific layout: split view garden + insight panel.
// Pencil drawing mode: draw stress lines → converts to storm intensity.

import SwiftUI
import PencilKit

// MARK: - iPad Root Layout

struct iPadRootView: View {
    @EnvironmentObject var viewModel: EcosystemViewModel
    @Environment(\.horizontalSizeClass) var hSizeClass
    @State private var columnVisibility: NavigationSplitViewVisibility = .all
    @State private var showPencilCanvas: Bool = false

    var body: some View {
        if hSizeClass == .regular {
            iPadSplitView(showPencilCanvas: $showPencilCanvas)
        } else {
            // Compact (iPhone size on iPad) — use regular iPhone view
            ContentView()
        }
    }
}

// MARK: - iPad Split View

struct iPadSplitView: View {
    @EnvironmentObject var viewModel: EcosystemViewModel
    @Binding var showPencilCanvas: Bool
    @State private var selectedInsight: GardenInsight? = nil

    var body: some View {
        NavigationSplitView {
            // Sidebar: insights + stats
            iPadSidebarView(selectedInsight: $selectedInsight)
                .navigationTitle("MindGarden")
                .navigationBarTitleDisplayMode(.large)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            withAnimation { showPencilCanvas.toggle() }
                        } label: {
                            Label("Draw", systemImage: "pencil.tip")
                        }
                    }
                }
        } detail: {
            // Detail: full garden
            ZStack {
                GardenView()
                    .ignoresSafeArea()

                if showPencilCanvas {
                    PencilStressCanvas(isShowing: $showPencilCanvas)
                        .transition(.opacity)
                }
            }
            .ignoresSafeArea()
        }
        .navigationSplitViewStyle(.balanced)
    }
}

// MARK: - iPad Sidebar

struct iPadSidebarView: View {
    @EnvironmentObject var viewModel: EcosystemViewModel
    @Binding var selectedInsight: GardenInsight?

    var body: some View {
        List {
            // Balance card
            Section {
                VStack(spacing: 12) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Balance Index")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(.secondary)
                            Text("\(viewModel.balancePercentage)")
                                .font(.system(size: 44, weight: .bold, design: .rounded))
                                + Text(" / 100")
                                    .font(.system(size: 18, weight: .regular))
                                    .foregroundStyle(.secondary)
                        }
                        Spacer()
                        ZStack {
                            Circle()
                                .stroke(Color.secondary.opacity(0.15), lineWidth: 8)
                            Circle()
                                .trim(from: 0, to: viewModel.state.balanceIndex)
                                .stroke(Color(hex: viewModel.state.mood.colorHex),
                                        style: StrokeStyle(lineWidth: 8, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                                .animation(.spring(response: 1.0), value: viewModel.state.balanceIndex)
                        }
                        .frame(width: 70, height: 70)
                    }

                    HStack(spacing: 0) {
                        iPadStatCell(label: "Mood", value: viewModel.state.mood.displayName,
                                     color: Color(hex: viewModel.state.mood.colorHex))
                        Divider().frame(height: 30)
                        iPadStatCell(label: "Streak", value: "\(viewModel.state.streakDays)d",
                                     color: .orange)
                        Divider().frame(height: 30)
                        iPadStatCell(label: "Sessions", value: "\(viewModel.state.totalSessions)",
                                     color: Color(hex: "#87CEEB"))
                    }
                    .padding(.top, 4)
                }
                .padding(.vertical, 8)
            }

            // Quick mood log
            Section("Log Mood") {
                iPadMoodGrid()
            }

            // Insights
            Section("Insights (\(viewModel.unreadInsightCount) new)") {
                ForEach(viewModel.insights.prefix(10)) { insight in
                    iPadInsightRow(insight: insight)
                        .onTapGesture {
                            selectedInsight = insight
                            viewModel.markInsightRead(insight)
                        }
                }
            }

            // Plants
            Section("Garden (\(viewModel.state.activePlants.count) plants)") {
                ForEach(viewModel.state.activePlants) { plant in
                    iPadPlantRow(plant: plant)
                }
                Button {
                    viewModel.showingPlantPicker = true
                } label: {
                    Label("Plant a Seed", systemImage: "plus.circle")
                }
            }
        }
        .listStyle(.insetGrouped)
    }
}

struct iPadStatCell: View {
    let label: String
    let value: String
    let color: Color

    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(color)
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

struct iPadMoodGrid: View {
    @EnvironmentObject var viewModel: EcosystemViewModel

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 8) {
            ForEach(MoodState.allCases) { mood in
                Button {
                    viewModel.selectedMood = mood
                    viewModel.commitMoodSelection()
                } label: {
                    VStack(spacing: 4) {
                        Circle()
                            .fill(Color(hex: mood.colorHex).opacity(viewModel.state.mood == mood ? 1 : 0.25))
                            .frame(width: 36, height: 36)
                            .overlay(
                                Circle()
                                    .stroke(Color(hex: mood.colorHex), lineWidth: viewModel.state.mood == mood ? 2 : 0)
                            )
                        Text(mood.displayName)
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(viewModel.state.mood == mood ? Color(hex: mood.colorHex) : .secondary)
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 4)
    }
}

struct iPadInsightRow: View {
    let insight: GardenInsight

    var body: some View {
        HStack(spacing: 10) {
            if !insight.isRead {
                Circle().fill(Color.accentColor).frame(width: 7, height: 7)
            } else {
                Circle().fill(Color.clear).frame(width: 7, height: 7)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(insight.title)
                    .font(.system(size: 13, weight: insight.isRead ? .regular : .semibold))
                Text(insight.body)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 2)
    }
}

struct iPadPlantRow: View {
    let plant: GardenPlant

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color(hex: plant.associatedMood.colorHex).opacity(0.15))
                    .frame(width: 36, height: 36)
                Image(systemName: "leaf.fill")
                    .font(.system(size: 14))
                    .foregroundStyle(Color(hex: plant.associatedMood.colorHex))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(plant.species.displayName)
                    .font(.system(size: 13, weight: .semibold))
                HStack(spacing: 6) {
                    Text(plant.growthStage.stageName)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                    Text("·")
                        .foregroundStyle(.secondary)
                    Text("Health \(Int(plant.health * 100))%")
                        .font(.system(size: 11))
                        .foregroundStyle(plant.health > 0.6 ? .green : .orange)
                }
            }
            Spacer()
            // Health bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.secondary.opacity(0.1)).frame(height: 4)
                    Capsule()
                        .fill(plant.health > 0.6 ? Color.green : Color.orange)
                        .frame(width: geo.size.width * plant.health, height: 4)
                }
            }
            .frame(width: 60, height: 4)
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Pencil Stress Canvas

struct PencilStressCanvas: View {
    @EnvironmentObject var viewModel: EcosystemViewModel
    @Binding var isShowing: Bool
    @State private var canvasView = PKCanvasView()
    @State private var analyzedStress: Double = 0.0
    @State private var didAnalyze: Bool = false

    var body: some View {
        ZStack {
            // Semi-transparent overlay
            Color.black.opacity(0.5)
                .ignoresSafeArea()
                .onTapGesture { withAnimation { isShowing = false } }

            VStack(spacing: 0) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Draw Your Stress")
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        Text("Jagged = storm · Smooth curves = calm")
                            .font(.system(size: 13))
                            .foregroundStyle(.white.opacity(0.6))
                    }
                    Spacer()
                    Button {
                        withAnimation { isShowing = false }
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 28))
                            .foregroundStyle(.white.opacity(0.6))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
                .background(Color.black.opacity(0.4))

                // Canvas
                PencilKitCanvas(canvasView: $canvasView)
                    .frame(height: 280)
                    .background(Color.white.opacity(0.08))
                    .cornerRadius(16)
                    .padding(16)

                // Analysis result
                if didAnalyze {
                    HStack(spacing: 12) {
                        Image(systemName: analyzedStress > 0.5 ? "bolt.fill" : "leaf.fill")
                            .foregroundStyle(analyzedStress > 0.5 ? Color.orange : Color.green)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(analyzedStress > 0.7 ? "High stress detected — storm incoming"
                                 : analyzedStress > 0.4 ? "Moderate tension in your lines"
                                 : "Calm strokes — peaceful garden")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(.white)
                            Text("Storm intensity set to \(Int(analyzedStress * 100))%")
                                .font(.system(size: 11))
                                .foregroundStyle(.white.opacity(0.6))
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 8)
                }

                // Buttons
                HStack(spacing: 12) {
                    Button {
                        canvasView.drawing = PKDrawing()
                        didAnalyze = false
                    } label: {
                        Text("Clear")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.7))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(RoundedRectangle(cornerRadius: 14).fill(.white.opacity(0.12)))
                    }

                    Button {
                        let stress = analyzeDrawing(canvasView.drawing)
                        analyzedStress = stress
                        didAnalyze = true
                        // Apply to garden
                        let mood: MoodState = stress > 0.7 ? .overwhelmed : stress > 0.4 ? .anxious : .calm
                        viewModel.updateMoodFromWatch(mood: mood, intensity: stress)
                    } label: {
                        Text("Apply to Garden")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(
                                RoundedRectangle(cornerRadius: 14)
                                    .fill(LinearGradient(colors: [Color(hex: "#2D6A4F"), Color(hex: "#52734D")],
                                                         startPoint: .leading, endPoint: .trailing))
                            )
                    }
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 16)
                .padding(.bottom, 20)
            }
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(.ultraThinMaterial)
            )
            .padding(24)
            .frame(maxWidth: 520)
        }
    }

    /// Analyze stroke data to infer stress level.
    /// High angular variance + short strokes = stressed. Long smooth curves = calm.
    private func analyzeDrawing(_ drawing: PKDrawing) -> Double {
        let strokes = drawing.strokes
        guard !strokes.isEmpty else { return 0.3 }

        var angularVariance: Double = 0
        var totalPoints: Int = 0
        var shortStrokeCount: Int = 0

        for stroke in strokes {
            let points = stroke.path.map { $0.location }
            if points.count < 3 { shortStrokeCount += 1; continue }
            for i in 1..<(points.count - 1) {
                let a = points[i] - points[i - 1]
                let b = points[i + 1] - points[i]
                let angle = atan2(Double(a.x * b.y - a.y * b.x),
                                  Double(a.x * b.x + a.y * b.y))
                angularVariance += abs(angle)
                totalPoints += 1
            }
        }

        let avgVariance = totalPoints > 0 ? angularVariance / Double(totalPoints) : 0
        let shortRatio = Double(shortStrokeCount) / Double(strokes.count)

        // Normalize: high variance + short strokes → high stress
        let rawScore = (avgVariance / .pi) * 0.7 + shortRatio * 0.3
        return max(0, min(1, rawScore))
    }
}

// MARK: - PencilKit Canvas Wrapper

struct PencilKitCanvas: UIViewRepresentable {
    @Binding var canvasView: PKCanvasView

    func makeUIView(context: Context) -> PKCanvasView {
        canvasView.drawingPolicy = .anyInput
        canvasView.backgroundColor = .clear
        canvasView.tool = PKInkingTool(.pen, color: .white, width: 3)
        return canvasView
    }

    func updateUIView(_ uiView: PKCanvasView, context: Context) {}
}

// MARK: - Extensions

extension GrowthStage {
    var stageName: String {
        switch self {
        case .seed:     return "Seed"
        case .sprout:   return "Sprout"
        case .juvenile: return "Juvenile"
        case .mature:   return "Mature"
        case .blooming: return "Blooming"
        case .ancient:  return "Ancient"
        }
    }
}

extension CGPoint {
    static func - (lhs: CGPoint, rhs: CGPoint) -> CGPoint {
        CGPoint(x: lhs.x - rhs.x, y: lhs.y - rhs.y)
    }
}
