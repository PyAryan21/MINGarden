// MindGarden — GardenView.swift (iOS)
// Interactive 2D garden with particle weather system, plant layering, and haptic feedback

import SwiftUI

// MARK: - Garden View

struct GardenView: View {
    @EnvironmentObject var viewModel: EcosystemViewModel
    @State private var showPlantDetails: GardenPlant? = nil
    @State private var gardenScale: CGFloat = 1.0
    @State private var isDraggingPlant: Bool = false
    @State private var pendingPlantPosition: CGPoint? = nil

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Sky background
                SkyGradientView(viewModel: viewModel)
                    .ignoresSafeArea()

                // Sun / Moon
                CelestialBodyView(weather: viewModel.weatherState)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    .padding(.top, 60)
                    .padding(.trailing, 40)

                // Cloud layer
                CloudLayerView(coverage: viewModel.weatherState.cloudCoverage,
                               wind: viewModel.weatherState.windStrength)

                // Rain / fog particles
                WeatherParticleView(weather: viewModel.weatherState)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)

                // Lightning
                if viewModel.weatherState.lightningProbability > 0.1 {
                    LightningView(probability: viewModel.weatherState.lightningProbability)
                        .allowsHitTesting(false)
                }

                // Ground + plants
                VStack(spacing: 0) {
                    Spacer()
                    PlantLayerView(
                        plants: viewModel.state.activePlants,
                        weather: viewModel.weatherState,
                        geoSize: geo.size,
                        onPlantTap: { plant in
                            showPlantDetails = plant
                            HapticEngine.shared.play(.gentle)
                        }
                    )
                    GroundView(weather: viewModel.weatherState)
                        .frame(height: 80)
                }

                // Garden tap to plant
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture { location in
                        handleGardenTap(location: location, in: geo.size)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                // Overlay UI
                VStack {
                    GardenHeaderView()
                        .padding(.top, geo.safeAreaInsets.top + 8)

                    Spacer()

                    if viewModel.isInFocusSession {
                        FocusSessionOverlay()
                            .padding(.bottom, 100)
                    } else {
                        GardenStatsBar()
                            .padding(.bottom, 100)
                    }
                }
            }
        }
        .sheet(item: $showPlantDetails) { plant in
            PlantDetailSheet(plant: plant)
                .environmentObject(viewModel)
        }
        .sheet(isPresented: $viewModel.showingPlantPicker) {
            PlantPickerSheet()
                .environmentObject(viewModel)
        }
        .ignoresSafeArea()
    }

    private func handleGardenTap(location: CGPoint, in size: CGSize) {
        let normalized = PlantPosition(
            x: location.x / size.width,
            y: location.y / size.height
        )
        // Long press would plant a seed — tap just shows tooltip
        // For now, show plant picker if tapping lower half
        if normalized.y > 0.5 {
            viewModel.showingPlantPicker = true
        }
    }
}

// MARK: - Sky Gradient

struct SkyGradientView: View {
    @ObservedObject var viewModel: EcosystemViewModel

    var body: some View {
        LinearGradient(
            colors: viewModel.skyGradientColors,
            startPoint: .top,
            endPoint: .bottom
        )
        .animation(.easeInOut(duration: 3.0), value: viewModel.skyGradientColors.map(\.description))
    }
}

// MARK: - Celestial Body

struct CelestialBodyView: View {
    let weather: WeatherState
    @State private var glowPulse: Bool = false

    var body: some View {
        ZStack {
            // Glow ring
            Circle()
                .fill(Color.yellow.opacity(weather.sunIntensity * 0.3))
                .frame(width: 80, height: 80)
                .blur(radius: 20)
                .scaleEffect(glowPulse ? 1.2 : 1.0)

            // Sun
            Circle()
                .fill(
                    RadialGradient(
                        colors: [.white, Color(hex: "#FFD93D"), Color(hex: "#FF8C00")],
                        center: .topLeading,
                        startRadius: 2,
                        endRadius: 30
                    )
                )
                .frame(width: 48, height: 48)
                .opacity(weather.sunIntensity)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 3.0).repeatForever(autoreverses: true)) {
                glowPulse = true
            }
        }
    }
}

// MARK: - Cloud Layer

struct CloudLayerView: View {
    let coverage: Double
    let wind: Double

    @State private var offset1: CGFloat = 0
    @State private var offset2: CGFloat = 100

    var body: some View {
        GeometryReader { geo in
            ZStack {
                CloudShape()
                    .fill(.white.opacity(coverage * 0.8))
                    .frame(width: 160, height: 70)
                    .offset(x: offset1 - geo.size.width * 0.2, y: 80)
                    .blur(radius: 8)

                CloudShape()
                    .fill(.white.opacity(coverage * 0.6))
                    .frame(width: 220, height: 90)
                    .offset(x: offset2 + geo.size.width * 0.1, y: 130)
                    .blur(radius: 12)

                CloudShape()
                    .fill(Color(hex: "#8B9BB4").opacity(coverage * 0.5))
                    .frame(width: 180, height: 80)
                    .offset(x: offset1 * 0.7 + geo.size.width * 0.4, y: 60)
                    .blur(radius: 10)
            }
        }
        .onAppear {
            withAnimation(.linear(duration: 20.0 / max(wind, 0.1)).repeatForever(autoreverses: false)) {
                offset1 = 400
            }
            withAnimation(.linear(duration: 28.0 / max(wind, 0.1)).repeatForever(autoreverses: false)) {
                offset2 = -300
            }
        }
        .allowsHitTesting(false)
    }
}

// Custom cloud shape
struct CloudShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width, h = rect.height
        path.addEllipse(in: CGRect(x: w * 0.1, y: h * 0.35, width: w * 0.5, height: h * 0.65))
        path.addEllipse(in: CGRect(x: w * 0.3, y: h * 0.1, width: w * 0.4, height: h * 0.55))
        path.addEllipse(in: CGRect(x: w * 0.55, y: h * 0.3, width: w * 0.38, height: h * 0.7))
        path.addRect(CGRect(x: w * 0.1, y: h * 0.6, width: w * 0.83, height: h * 0.4))
        return path
    }
}

// MARK: - Weather Particles (Rain, Fog, Snow)

struct WeatherParticleView: View {
    let weather: WeatherState

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0/60.0)) { timeline in
            Canvas { context, size in
                let time = timeline.date.timeIntervalSinceReferenceDate

                // Rain drops
                if weather.rainIntensity > 0.05 {
                    let dropCount = Int(weather.rainIntensity * 200)
                    for i in 0..<dropCount {
                        let seed = Double(i) * 0.137
                        let x = (seed.truncatingRemainder(dividingBy: 1.0)) * size.width
                        let y = ((seed * 7.3 + time * (0.5 + weather.windStrength * 0.5)).truncatingRemainder(dividingBy: 1.0)) * size.height * 1.2 - size.height * 0.1
                        let length: CGFloat = 8 + CGFloat(weather.rainIntensity * 12)
                        let angle = -0.2 + weather.windStrength * 0.3

                        var drop = Path()
                        drop.move(to: CGPoint(x: x, y: y))
                        drop.addLine(to: CGPoint(
                            x: x + length * CGFloat(sin(angle)),
                            y: y + length * CGFloat(cos(angle))
                        ))

                        context.stroke(drop, with: .color(.white.opacity(0.3)), lineWidth: 1)
                    }
                }

                // Fog layer
                if weather.fogDensity > 0.1 {
                    let fogOpacity = weather.fogDensity * 0.4
                    context.fill(
                        Path(CGRect(x: 0, y: size.height * 0.5, width: size.width, height: size.height * 0.5)),
                        with: .color(Color.white.opacity(fogOpacity))
                    )
                }
            }
        }
    }
}

// MARK: - Lightning View

struct LightningView: View {
    let probability: Double
    @State private var isVisible: Bool = false
    @State private var lightningPath: Path = Path()

    var body: some View {
        GeometryReader { geo in
            if isVisible {
                lightningPath
                    .stroke(Color.white.opacity(0.9), lineWidth: 2)
                    .shadow(color: .yellow, radius: 8)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .onAppear { scheduleLightning() }
        .allowsHitTesting(false)
    }

    private func scheduleLightning() {
        let delay = Double.random(in: 2.0...(8.0 / probability))
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            lightningPath = generateLightningPath()
            withAnimation(.easeIn(duration: 0.05)) { isVisible = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                withAnimation(.easeOut(duration: 0.2)) { isVisible = false }
                scheduleLightning()
            }
        }
    }

    private func generateLightningPath() -> Path {
        var path = Path()
        let startX = CGFloat.random(in: 100...300)
        path.move(to: CGPoint(x: startX, y: 50))
        var y: CGFloat = 50
        var x: CGFloat = startX
        while y < 500 {
            let dx = CGFloat.random(in: -40...40)
            let dy = CGFloat.random(in: 20...60)
            x += dx; y += dy
            path.addLine(to: CGPoint(x: x, y: y))
        }
        return path
    }
}

// MARK: - Plant Layer

struct PlantLayerView: View {
    let plants: [GardenPlant]
    let weather: WeatherState
    let geoSize: CGSize
    let onPlantTap: (GardenPlant) -> Void

    var body: some View {
        ZStack {
            // Sort by layer (background first)
            let sorted = plants.sorted { $0.position.layer < $1.position.layer }
            ForEach(sorted) { plant in
                PlantView(plant: plant, weather: weather)
                    .position(
                        x: plant.position.x * geoSize.width,
                        y: geoSize.height * 0.65 + plant.position.y * 60
                    )
                    .onTapGesture { onPlantTap(plant) }
            }
        }
        .frame(height: geoSize.height * 0.6)
    }
}

// MARK: - Individual Plant View

struct PlantView: View {
    let plant: GardenPlant
    let weather: WeatherState
    @State private var sway: Double = 0
    @State private var bloomPulse: Bool = false

    var plantHeight: CGFloat {
        let base: CGFloat = 30
        let growth = CGFloat(plant.growthStage.rawValue) * 15
        return base + growth
    }

    var plantWidth: CGFloat { plantHeight * 0.6 }

    var body: some View {
        ZStack {
            switch plant.species {
            case .oak:       OakView(stage: plant.growthStage, health: plant.health)
            case .lavender:  LavenderView(stage: plant.growthStage, bloom: plant.bloomIntensity)
            case .cherry:    CherryBlossomView(stage: plant.growthStage, bloom: plant.bloomIntensity)
            case .cactus:    CactusView(stage: plant.growthStage)
            case .moss:      MossView(stage: plant.growthStage)
            case .sunflower: SunflowerView(stage: plant.growthStage, bloom: plant.bloomIntensity)
            case .fern:      FernView(stage: plant.growthStage)
            case .lotus:     LotusView(stage: plant.growthStage, bloom: plant.bloomIntensity)
            }
        }
        .rotationEffect(.degrees(sway))
        .onAppear {
            let windSway = weather.windStrength * 3.0
            withAnimation(.easeInOut(duration: 2.0 + Double.random(in: 0...1))
                .repeatForever(autoreverses: true)) {
                sway = windSway * (Bool.random() ? 1 : -1)
            }
        }
        .onChange(of: weather.windStrength) { newWind in
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                sway = newWind * 3.0 * (Bool.random() ? 1 : -1)
            }
        }
    }
}

// MARK: - Plant Shape Views

struct OakView: View {
    let stage: GrowthStage
    let health: Double
    var size: CGFloat { 20 + CGFloat(stage.rawValue) * 16 }

    var body: some View {
        ZStack {
            // Trunk
            RoundedRectangle(cornerRadius: 3)
                .fill(Color(hex: "#8B6914"))
                .frame(width: max(4, size * 0.15), height: size * 0.6)
                .offset(y: size * 0.2)

            // Canopy layers
            ForEach(0..<min(stage.rawValue + 1, 3), id: \.self) { layer in
                Circle()
                    .fill(Color(hex: health > 0.5 ? "#2D6A4F" : "#4A7856").opacity(health))
                    .frame(width: size - CGFloat(layer) * 8, height: (size - CGFloat(layer) * 8) * 0.85)
                    .offset(y: -CGFloat(layer) * 8)
            }
        }
        .frame(width: size, height: size * 1.2)
    }
}

struct LavenderView: View {
    let stage: GrowthStage
    let bloom: Double
    var stalkCount: Int { min(stage.rawValue + 2, 7) }

    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<stalkCount, id: \.self) { i in
                VStack(spacing: 0) {
                    Capsule()
                        .fill(Color(hex: "#9B59B6").opacity(0.3 + bloom * 0.7))
                        .frame(width: 4, height: 10 + CGFloat(stage.rawValue) * 2)
                    Rectangle()
                        .fill(Color(hex: "#52734D"))
                        .frame(width: 2, height: 12 + CGFloat(stage.rawValue) * 3)
                }
                .offset(y: CGFloat(i % 2) * -3)
            }
        }
    }
}

struct CherryBlossomView: View {
    let stage: GrowthStage
    let bloom: Double

    var body: some View {
        ZStack {
            // Trunk
            RoundedRectangle(cornerRadius: 2)
                .fill(Color(hex: "#5C3317"))
                .frame(width: 6, height: 30 + CGFloat(stage.rawValue) * 10)
                .offset(y: 10)

            // Blossom cloud
            if stage >= .juvenile {
                ZStack {
                    ForEach(0..<8, id: \.self) { i in
                        Circle()
                            .fill(Color(hex: "#FFB7C5").opacity(bloom))
                            .frame(width: 12, height: 12)
                            .offset(
                                x: cos(Double(i) * .pi / 4) * 18,
                                y: sin(Double(i) * .pi / 4) * 14 - 10
                            )
                    }
                }
            }
        }
    }
}

struct CactusView: View {
    let stage: GrowthStage
    var height: CGFloat { 20 + CGFloat(stage.rawValue) * 10 }

    var body: some View {
        ZStack {
            // Main body
            Capsule()
                .fill(Color(hex: "#52734D"))
                .frame(width: height * 0.3, height: height)

            // Arms
            if stage >= .juvenile {
                HStack(spacing: height * 0.6) {
                    CactusArm().frame(width: height * 0.22, height: height * 0.4)
                    CactusArm().frame(width: height * 0.22, height: height * 0.4).scaleEffect(x: -1)
                }
                .offset(y: -height * 0.15)
            }
        }
    }
}

struct CactusArm: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addCurve(to: CGPoint(x: rect.midX, y: rect.minY),
                      control1: CGPoint(x: rect.minX, y: rect.minY),
                      control2: CGPoint(x: rect.midX, y: rect.minY))
        return path
    }
}

struct MossView: View {
    let stage: GrowthStage

    var body: some View {
        ZStack {
            ForEach(0..<(stage.rawValue + 2), id: \.self) { i in
                Ellipse()
                    .fill(Color(hex: "#4A7856").opacity(0.7))
                    .frame(width: CGFloat(12 + i * 8), height: CGFloat(6 + i * 4))
                    .offset(x: CGFloat(i % 3 - 1) * 5, y: CGFloat(-i * 2))
            }
        }
    }
}

struct SunflowerView: View {
    let stage: GrowthStage
    let bloom: Double
    var height: CGFloat { 25 + CGFloat(stage.rawValue) * 15 }

    var body: some View {
        ZStack {
            // Stem
            Rectangle()
                .fill(Color(hex: "#52734D"))
                .frame(width: 4, height: height)
                .offset(y: height * 0.3)

            // Petals
            if stage >= .mature {
                ForEach(0..<12, id: \.self) { i in
                    Ellipse()
                        .fill(Color(hex: "#FFD93D").opacity(bloom))
                        .frame(width: 10, height: 18)
                        .offset(y: -14)
                        .rotationEffect(.degrees(Double(i) * 30))
                }
            }

            // Center
            if stage >= .mature {
                Circle()
                    .fill(Color(hex: "#8B4513"))
                    .frame(width: 16, height: 16)
                    .offset(y: -height * 0.1)
            }
        }
    }
}

struct FernView: View {
    let stage: GrowthStage

    var body: some View {
        ZStack {
            ForEach(0..<(stage.rawValue + 2), id: \.self) { i in
                FernFrond()
                    .fill(Color(hex: "#2D6A4F").opacity(0.8))
                    .frame(width: 30 + CGFloat(i) * 8, height: 15 + CGFloat(i) * 5)
                    .rotationEffect(.degrees(Double(i) * 25 - 30))
                    .offset(x: CGFloat(i % 2 == 0 ? 1 : -1) * CGFloat(i * 4))
            }
        }
    }
}

struct FernFrond: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addCurve(
            to: CGPoint(x: rect.maxX, y: rect.midY),
            control1: CGPoint(x: rect.midX, y: rect.maxY),
            control2: CGPoint(x: rect.maxX, y: rect.maxY)
        )
        path.addCurve(
            to: CGPoint(x: rect.minX, y: rect.maxY),
            control1: CGPoint(x: rect.maxX, y: rect.minY),
            control2: CGPoint(x: rect.midX, y: rect.minY)
        )
        return path
    }
}

struct LotusView: View {
    let stage: GrowthStage
    let bloom: Double

    var body: some View {
        ZStack {
            // Water pad
            Ellipse()
                .fill(Color(hex: "#2D6A4F").opacity(0.6))
                .frame(width: 35, height: 15)
                .offset(y: 8)

            // Petals
            if stage >= .juvenile {
                ForEach(0..<6, id: \.self) { i in
                    Ellipse()
                        .fill(
                            LinearGradient(colors: [Color(hex: "#FFB7C5"), Color(hex: "#FF69B4")],
                                         startPoint: .top, endPoint: .bottom)
                        )
                        .opacity(bloom)
                        .frame(width: 10, height: 20)
                        .offset(y: -10)
                        .rotationEffect(.degrees(Double(i) * 60))
                }

                // Center
                Circle()
                    .fill(Color(hex: "#FFD93D"))
                    .frame(width: 10, height: 10)
                    .offset(y: -10)
            }
        }
    }
}

// MARK: - Ground View

struct GroundView: View {
    let weather: WeatherState

    var groundColor: Color {
        weather.rainIntensity > 0.4 ? Color(hex: "#4A3728") : Color(hex: "#5C4033")
    }

    var body: some View {
        ZStack(alignment: .top) {
            groundColor
            // Grass fringe
            GeometryReader { geo in
                Canvas { ctx, size in
                    let grassCount = 60
                    for i in 0..<grassCount {
                        let x = CGFloat(i) / CGFloat(grassCount) * size.width
                        let h = CGFloat.random(in: 8...18)
                        var blade = Path()
                        blade.move(to: CGPoint(x: x, y: 0))
                        blade.addQuadCurve(
                            to: CGPoint(x: x + CGFloat.random(in: -6...6), y: -h),
                            control: CGPoint(x: x + CGFloat.random(in: -4...4), y: -h * 0.5)
                        )
                        ctx.stroke(blade, with: .color(Color(hex: "#4A7856").opacity(0.9)), lineWidth: 1.5)
                    }
                }
            }
            .frame(height: 18)
        }
    }
}

// MARK: - Garden Header

struct GardenHeaderView: View {
    @EnvironmentObject var viewModel: EcosystemViewModel

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("MindGarden")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.3), radius: 3)
                HStack(spacing: 6) {
                    Circle()
                        .fill(Color(hex: viewModel.state.mood.colorHex))
                        .frame(width: 8, height: 8)
                    Text(viewModel.state.mood.displayName)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.white.opacity(0.85))
                        .shadow(color: .black.opacity(0.3), radius: 2)
                }
            }
            Spacer()

            // Streak badge
            HStack(spacing: 4) {
                Image(systemName: "flame.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(Color(hex: "#FF6B35"))
                Text("\(viewModel.state.streakDays)")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Capsule().fill(.black.opacity(0.3)))

            // Insight badge
            Button {
                viewModel.showingInsightPanel = true
            } label: {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 20))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.3), radius: 2)
                    if viewModel.unreadInsightCount > 0 {
                        Circle()
                            .fill(Color(hex: "#FF6B35"))
                            .frame(width: 10, height: 10)
                            .offset(x: 4, y: -4)
                    }
                }
            }
        }
        .padding(.horizontal, 20)
    }
}

// MARK: - Garden Stats Bar

struct GardenStatsBar: View {
    @EnvironmentObject var viewModel: EcosystemViewModel

    var body: some View {
        HStack(spacing: 16) {
            StatPill(
                label: "Balance",
                value: "\(viewModel.balancePercentage)%",
                icon: "leaf.fill",
                color: Color(hex: "#6BCB77")
            )
            StatPill(
                label: "Garden",
                value: viewModel.gardenHealthSummary,
                icon: "sun.max.fill",
                color: Color(hex: "#FFD93D")
            )
            if let hr = viewModel.state.lastHeartRate {
                StatPill(
                    label: "Heart Rate",
                    value: "\(Int(hr)) bpm",
                    icon: "heart.fill",
                    color: Color(hex: "#FF6B6B")
                )
            }
        }
        .padding(.horizontal, 20)
    }
}

struct StatPill: View {
    let label: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(color)
            VStack(alignment: .leading, spacing: 0) {
                Text(label)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.white.opacity(0.6))
                Text(value)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(RoundedRectangle(cornerRadius: 12).fill(.black.opacity(0.35)))
    }
}

// MARK: - Focus Session Overlay

struct FocusSessionOverlay: View {
    @EnvironmentObject var viewModel: EcosystemViewModel
    @State private var ringAnimation: Bool = false

    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.15), lineWidth: 8)
                    .frame(width: 100, height: 100)

                Circle()
                    .trim(from: 0, to: viewModel.focusProgress)
                    .stroke(
                        LinearGradient(colors: [Color(hex: "#6BCB77"), Color(hex: "#87CEEB")],
                                      startPoint: .topLeading, endPoint: .bottomTrailing),
                        style: StrokeStyle(lineWidth: 8, lineCap: .round)
                    )
                    .frame(width: 100, height: 100)
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 1.0), value: viewModel.focusProgress)

                VStack(spacing: 2) {
                    Text(viewModel.formattedFocusTime)
                        .font(.system(size: 22, weight: .bold, design: .monospaced))
                        .foregroundStyle(.white)
                    Text("Focus")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.white.opacity(0.6))
                }
            }

            Button {
                viewModel.endFocusSession(moodAfter: viewModel.selectedMood)
                HapticEngine.shared.play(.intense)
            } label: {
                Text("End Session")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.8))
                    .padding(.horizontal, 20)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(.white.opacity(0.15)))
            }
        }
        .padding(20)
        .background(RoundedRectangle(cornerRadius: 24).fill(.black.opacity(0.4)))
        .padding(.horizontal, 100)
    }
}
