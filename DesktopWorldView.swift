// MindGarden — macOS Views
// Cinematic desktop garden with mouse parallax, Metal sky shader, and Menu Bar mini-garden

#if os(macOS)
import SwiftUI
import AppKit
import MetalKit

// MARK: - macOS App Entry

@main
struct MindGardenMacApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var viewModel = EcosystemViewModel()
    @StateObject private var menuBarManager = MenuBarManager.shared

    var body: some Scene {
        WindowGroup {
            DesktopWorldView()
                .environmentObject(viewModel)
                .environmentObject(menuBarManager)
                .frame(minWidth: 900, minHeight: 600)
        }
        .windowStyle(.hiddenTitleBar)
        .windowToolbarStyle(.unified(showsTitle: false))

        // Settings window
        Settings {
            MacSettingsView()
                .environmentObject(viewModel)
        }
    }
}

// MARK: - App Delegate (Menu Bar setup)

class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        MenuBarManager.shared.setup()
    }
}

// MARK: - Desktop World View (main macOS canvas)

struct DesktopWorldView: View {
    @EnvironmentObject var viewModel: EcosystemViewModel
    @State private var mouseLocation: CGPoint = .zero
    @State private var isMouseTracking: Bool = true

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Metal Sky Shader
                MetalSkyView(
                    weather: viewModel.weatherState,
                    mood: viewModel.state.mood
                )
                .ignoresSafeArea()

                // Parallax cloud layer
                CloudLayerView(coverage: viewModel.weatherState.cloudCoverage,
                               wind: viewModel.weatherState.windStrength)
                    .offset(
                        x: viewModel.parallaxOffset.width * -0.3,
                        y: viewModel.parallaxOffset.height * -0.1
                    )
                    .ignoresSafeArea()

                // Distant mountain silhouettes (Mac-exclusive)
                MountainLayerView(weather: viewModel.weatherState)
                    .offset(x: viewModel.parallaxOffset.width * -0.15)
                    .frame(maxHeight: .infinity, alignment: .bottom)
                    .offset(y: geo.size.height * 0.1)

                // Rain
                WeatherParticleView(weather: viewModel.weatherState)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)

                // Lightning
                if viewModel.weatherState.lightningProbability > 0.05 {
                    LightningView(probability: viewModel.weatherState.lightningProbability)
                        .allowsHitTesting(false)
                }

                // Plants (wide landscape layout)
                DesktopPlantLayerView(
                    plants: viewModel.state.activePlants,
                    weather: viewModel.weatherState,
                    parallax: viewModel.parallaxOffset,
                    geoSize: geo.size
                )

                // Ground
                GroundView(weather: viewModel.weatherState)
                    .frame(maxHeight: .infinity, alignment: .bottom)
                    .frame(height: 100)

                // macOS HUD overlay
                VStack {
                    MacHUDView()
                        .padding(.top, 20)
                    Spacer()
                    MacBottomBar()
                        .padding(.bottom, 20)
                }
            }
            .background(MouseTrackingView { location in
                let normalized = CGSize(
                    width: (location.x / geo.size.width - 0.5) * 2,
                    height: (location.y / geo.size.height - 0.5) * 2
                )
                viewModel.updateParallax(offset: CGSize(
                    width: normalized.width * 30,
                    height: normalized.height * 15
                ))
            })
        }
        .ignoresSafeArea()
    }
}

// MARK: - Metal Sky View

struct MetalSkyView: NSViewRepresentable {
    let weather: WeatherState
    let mood: MoodState

    func makeNSView(context: Context) -> MTKView {
        let view = MTKView()
        view.device = MTLCreateSystemDefaultDevice()
        view.clearColor = MTLClearColorMake(0.33, 0.62, 0.84, 1.0)
        view.isPaused = false
        view.enableSetNeedsDisplay = false

        if let device = view.device {
            context.coordinator.setup(device: device, view: view)
        }
        return view
    }

    func updateNSView(_ nsView: MTKView, context: Context) {
        context.coordinator.update(weather: weather, mood: mood)
    }

    func makeCoordinator() -> SkyRenderer {
        SkyRenderer()
    }
}

// MARK: - Sky Renderer (Metal)

class SkyRenderer: NSObject, MTKViewDelegate {
    private var device: MTLDevice?
    private var commandQueue: MTLCommandQueue?
    private var pipelineState: MTLRenderPipelineState?
    private var weather: WeatherState = WeatherState()
    private var mood: MoodState = .neutral
    private var time: Float = 0

    struct Uniforms {
        var time: Float
        var rainIntensity: Float
        var cloudCoverage: Float
        var sunIntensity: Float
        var moodR: Float
        var moodG: Float
        var moodB: Float
    }

    func setup(device: MTLDevice, view: MTKView) {
        self.device = device
        self.commandQueue = device.makeCommandQueue()

        let library = device.makeDefaultLibrary()
        let vertexFunc = library?.makeFunction(name: "skyVertex")
        let fragFunc = library?.makeFunction(name: "skyFragment")

        let desc = MTLRenderPipelineDescriptor()
        desc.vertexFunction = vertexFunc
        desc.fragmentFunction = fragFunc
        desc.colorAttachments[0].pixelFormat = view.colorPixelFormat

        pipelineState = try? device.makeRenderPipelineState(descriptor: desc)
        view.delegate = self
    }

    func update(weather: WeatherState, mood: MoodState) {
        self.weather = weather
        self.mood = mood
    }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

    func draw(in view: MTKView) {
        time += 0.016
        guard let drawable = view.currentDrawable,
              let descriptor = view.currentRenderPassDescriptor,
              let cmdBuffer = commandQueue?.makeCommandBuffer(),
              let encoder = cmdBuffer.makeRenderCommandEncoder(descriptor: descriptor),
              let pipeline = pipelineState else { return }

        encoder.setRenderPipelineState(pipeline)

        // Compute sky color from mood
        var uniforms = buildUniforms()
        encoder.setFragmentBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 0)

        // Draw full-screen quad
        encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
        encoder.endEncoding()
        cmdBuffer.present(drawable)
        cmdBuffer.commit()
    }

    private func buildUniforms() -> Uniforms {
        let hex = mood.colorHex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var rgb: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&rgb)
        return Uniforms(
            time: time,
            rainIntensity: Float(weather.rainIntensity),
            cloudCoverage: Float(weather.cloudCoverage),
            sunIntensity: Float(weather.sunIntensity),
            moodR: Float((rgb & 0xff0000) >> 16) / 255,
            moodG: Float((rgb & 0x00ff00) >> 8) / 255,
            moodB: Float(rgb & 0x0000ff) / 255
        )
    }
}

// MARK: - Sky Metal Shaders (in .metal file — shown here as reference)
// File: MindGarden/macOS/Shaders/SkyShader.metal
/*
 #include <metal_stdlib>
 using namespace metal;

 struct Uniforms {
     float time;
     float rainIntensity;
     float cloudCoverage;
     float sunIntensity;
     float moodR, moodG, moodB;
 };

 vertex float4 skyVertex(uint vertexID [[vertex_id]]) {
     float2 positions[4] = { {-1,-1}, {1,-1}, {-1,1}, {1,1} };
     return float4(positions[vertexID], 0, 1);
 }

 fragment float4 skyFragment(float4 pos [[position]],
                              constant Uniforms& u [[buffer(0)]]) {
     float2 uv = pos.xy / float2(1920, 1080);
     // Animated gradient sky based on mood color
     float3 topColor = float3(u.moodR * 0.4, u.moodG * 0.5, u.moodB * 0.8);
     float3 bottomColor = float3(u.moodR * 0.7, u.moodG * 0.85, u.moodB);
     float3 sky = mix(topColor, bottomColor, uv.y);
     // Cloud layer
     float cloud = fract(sin(dot(uv + u.time * 0.01, float2(12.9898, 78.233))) * 43758.5453);
     sky = mix(sky, float3(0.9, 0.9, 0.95), cloud * u.cloudCoverage * 0.4);
     // Darken for rain
     sky *= (1.0 - u.rainIntensity * 0.5);
     return float4(sky, 1.0);
 }
*/

// MARK: - Mouse Tracking View (NSViewRepresentable)

struct MouseTrackingView: NSViewRepresentable {
    let onMove: (CGPoint) -> Void

    func makeNSView(context: Context) -> NSView {
        let view = MouseTrackableNSView()
        view.onMove = onMove
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}

class MouseTrackableNSView: NSView {
    var onMove: ((CGPoint) -> Void)?

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach { removeTrackingArea($0) }
        addTrackingArea(NSTrackingArea(
            rect: bounds,
            options: [.mouseMoved, .activeAlways, .inVisibleRect],
            owner: self
        ))
    }

    override func mouseMoved(with event: NSEvent) {
        let loc = convert(event.locationInWindow, from: nil)
        onMove?(loc)
    }
}

// MARK: - Mountain Layer (Mac exclusive)

struct MountainLayerView: View {
    let weather: WeatherState

    var mountainOpacity: Double { 0.3 + weather.fogDensity * 0.2 }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Far mountains
                MountainShape(peaks: [
                    CGPoint(x: 0.0, y: 0.4),
                    CGPoint(x: 0.15, y: 0.0),
                    CGPoint(x: 0.3, y: 0.25),
                    CGPoint(x: 0.45, y: 0.05),
                    CGPoint(x: 0.6, y: 0.3),
                    CGPoint(x: 0.75, y: 0.1),
                    CGPoint(x: 0.9, y: 0.2),
                    CGPoint(x: 1.0, y: 0.35),
                ])
                .fill(Color(hex: "#4A5568").opacity(mountainOpacity * 0.6))
                .frame(width: geo.size.width, height: 200)

                // Near mountains
                MountainShape(peaks: [
                    CGPoint(x: 0.0, y: 0.6),
                    CGPoint(x: 0.2, y: 0.1),
                    CGPoint(x: 0.4, y: 0.45),
                    CGPoint(x: 0.55, y: 0.2),
                    CGPoint(x: 0.7, y: 0.5),
                    CGPoint(x: 0.85, y: 0.15),
                    CGPoint(x: 1.0, y: 0.55),
                ])
                .fill(Color(hex: "#2D3748").opacity(mountainOpacity))
                .frame(width: geo.size.width, height: 180)
                .offset(y: 30)
            }
        }
    }
}

struct MountainShape: Shape {
    let peaks: [CGPoint]

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard peaks.count >= 2 else { return path }

        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: peaks[0].x * rect.width, y: peaks[0].y * rect.height))

        for peak in peaks.dropFirst() {
            path.addLine(to: CGPoint(x: peak.x * rect.width, y: peak.y * rect.height))
        }

        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

// MARK: - Desktop Plant Layer (wider, layered parallax)

struct DesktopPlantLayerView: View {
    let plants: [GardenPlant]
    let weather: WeatherState
    let parallax: CGSize
    let geoSize: CGSize

    var body: some View {
        ZStack {
            let sorted = plants.sorted { $0.position.layer < $1.position.layer }
            ForEach(sorted) { plant in
                PlantView(plant: plant, weather: weather)
                    .scaleEffect(1.2 + Double(plant.position.layer) * 0.3) // Larger in foreground
                    .position(
                        x: plant.position.x * geoSize.width,
                        y: geoSize.height * 0.6
                    )
                    .offset(
                        x: parallax.width * Double(plant.position.layer + 1) * 0.05,
                        y: parallax.height * Double(plant.position.layer + 1) * 0.03
                    )
            }
        }
        .frame(height: geoSize.height * 0.7)
    }
}

// MARK: - macOS HUD

struct MacHUDView: View {
    @EnvironmentObject var viewModel: EcosystemViewModel

    var body: some View {
        HStack {
            // Left: App identity
            HStack(spacing: 10) {
                Image(systemName: "leaf.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color(hex: viewModel.state.mood.colorHex))

                VStack(alignment: .leading, spacing: 2) {
                    Text("MindGarden")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text(viewModel.state.mood.displayName + " · " + viewModel.gardenHealthSummary)
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.7))
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 12).fill(.black.opacity(0.4)))

            Spacer()

            // Right: Stats
            HStack(spacing: 12) {
                MacStatBadge(icon: "flame.fill", value: "\(viewModel.state.streakDays)d",
                             color: .orange)
                MacStatBadge(icon: "leaf.fill", value: "\(viewModel.balancePercentage)%",
                             color: Color(hex: "#6BCB77"))
                if let hr = viewModel.state.lastHeartRate {
                    MacStatBadge(icon: "heart.fill", value: "\(Int(hr))",
                                 color: Color(hex: "#FF6B6B"))
                }

                // Mood picker button
                Button {
                    // Open mood popover
                } label: {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(Color(hex: viewModel.state.mood.colorHex))
                            .frame(width: 10, height: 10)
                        Text("Log Mood")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(RoundedRectangle(cornerRadius: 10).fill(.white.opacity(0.15)))
                    .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 12).fill(.black.opacity(0.4)))
        }
        .padding(.horizontal, 30)
    }
}

struct MacStatBadge: View {
    let icon: String
    let value: String
    let color: Color

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(color)
            Text(value)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
        }
    }
}

// MARK: - macOS Bottom Bar (Keyboard shortcuts + actions)

struct MacBottomBar: View {
    @EnvironmentObject var viewModel: EcosystemViewModel

    var body: some View {
        HStack(spacing: 0) {
            // Mood quick-select
            ForEach([MoodState.serene, .calm, .focused, .joyful, .neutral, .anxious, .overwhelmed, .exhausted], id: \.self) { mood in
                Button {
                    viewModel.selectedMood = mood
                    viewModel.commitMoodSelection()
                } label: {
                    VStack(spacing: 3) {
                        Circle()
                            .fill(Color(hex: mood.colorHex).opacity(viewModel.selectedMood == mood ? 1.0 : 0.4))
                            .frame(width: 12, height: 12)
                        Text(mood.displayName)
                            .font(.system(size: 9, weight: viewModel.selectedMood == mood ? .semibold : .regular))
                            .foregroundStyle(viewModel.selectedMood == mood ? .white : .white.opacity(0.5))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                }
                .buttonStyle(.plain)
                .background(
                    viewModel.selectedMood == mood
                        ? RoundedRectangle(cornerRadius: 8).fill(.white.opacity(0.12))
                        : nil
                )
            }

            Spacer()

            // Focus session shortcuts
            Button("⌘F Focus") {
                viewModel.startFocusSession(minutes: 25)
            }
            .keyboardShortcut("f", modifiers: .command)
            .buttonStyle(.plain)
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(.white.opacity(0.6))
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(Capsule().fill(.white.opacity(0.1)))
        }
        .padding(.horizontal, 30)
        .padding(.vertical, 10)
        .background(Rectangle().fill(.black.opacity(0.3)))
    }
}

// MARK: - Mac Settings View

struct MacSettingsView: View {
    @EnvironmentObject var viewModel: EcosystemViewModel
    @AppStorage("autoStartFocus") var autoStartFocus = false
    @AppStorage("menuBarEnabled") var menuBarEnabled = true

    var body: some View {
        Form {
            Section("Garden") {
                Picker("Default Focus Duration", selection: .constant(25)) {
                    Text("15 minutes").tag(15)
                    Text("25 minutes").tag(25)
                    Text("45 minutes").tag(45)
                    Text("60 minutes").tag(60)
                }
                Toggle("Auto-start focus on app launch", isOn: $autoStartFocus)
            }

            Section("Menu Bar") {
                Toggle("Show MindGarden in Menu Bar", isOn: $menuBarEnabled)
                    .onChange(of: menuBarEnabled) { enabled in
                        enabled ? MenuBarManager.shared.show() : MenuBarManager.shared.hide()
                    }
            }

            Section("Sync") {
                LabeledContent("Last synced") {
                    Text(viewModel.state.lastUpdated.formatted(date: .omitted, time: .shortened))
                }
                LabeledContent("Watch connected") {
                    Text("Available in main app")
                }
            }
        }
        .formStyle(.grouped)
        .padding()
        .frame(width: 400, height: 300)
    }
}

// MARK: - Menu Bar Manager

public final class MenuBarManager: ObservableObject {
    public static let shared = MenuBarManager()
    private var statusItem: NSStatusItem?
    private var popover: NSPopover?

    private init() {}

    public func setup() {
        guard UserDefaults.standard.bool(forKey: "menuBarEnabled") != false else { return }
        show()
    }

    public func show() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        updateStatusItemIcon()

        popover = NSPopover()
        popover?.contentSize = NSSize(width: 280, height: 360)
        popover?.behavior = .transient
        popover?.contentViewController = NSHostingController(
            rootView: MenuBarGardenView()
                .environmentObject(EcosystemViewModel())
        )

        statusItem?.button?.action = #selector(togglePopover)
        statusItem?.button?.target = self
    }

    public func hide() {
        if let item = statusItem {
            NSStatusBar.system.removeStatusItem(item)
            statusItem = nil
        }
    }

    public func updateStatusItemIcon() {
        let cache = PersistenceService.shared.loadWidgetCache()
        let balance = Int(cache.balanceIndex * 100)
        statusItem?.button?.title = " \(balance)%"
        statusItem?.button?.image = NSImage(systemSymbolName: "leaf.fill", accessibilityDescription: "MindGarden")
    }

    @objc private func togglePopover() {
        guard let button = statusItem?.button, let popover else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
    }
}

// MARK: - Menu Bar Mini Garden Popover

struct MenuBarGardenView: View {
    @EnvironmentObject var viewModel: EcosystemViewModel

    var body: some View {
        VStack(spacing: 0) {
            // Mini garden canvas
            ZStack {
                LinearGradient(colors: viewModel.skyGradientColors, startPoint: .top, endPoint: .bottom)
                WeatherParticleView(weather: viewModel.weatherState)
                    .allowsHitTesting(false)

                GeometryReader { geo in
                    PlantLayerView(
                        plants: Array(viewModel.state.activePlants.prefix(4)),
                        weather: viewModel.weatherState,
                        geoSize: geo.size,
                        onPlantTap: { _ in }
                    )
                }

                GroundView(weather: viewModel.weatherState)
                    .frame(maxHeight: .infinity, alignment: .bottom)
                    .frame(height: 30)
            }
            .frame(height: 140)

            Divider()

            // Quick mood buttons
            VStack(spacing: 8) {
                Text("How are you feeling?")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .padding(.top, 12)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 8) {
                    ForEach(MoodState.allCases) { mood in
                        Button {
                            viewModel.selectedMood = mood
                            viewModel.commitMoodSelection()
                            MenuBarManager.shared.updateStatusItemIcon()
                        } label: {
                            VStack(spacing: 2) {
                                Circle()
                                    .fill(Color(hex: mood.colorHex).opacity(
                                        viewModel.state.mood == mood ? 1.0 : 0.3
                                    ))
                                    .frame(width: 28, height: 28)
                                    .overlay(
                                        Text(moodEmoji(mood))
                                            .font(.system(size: 14))
                                    )
                                Text(mood.displayName)
                                    .font(.system(size: 8))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 12)

                HStack(spacing: 8) {
                    StatMiniPill(label: "Balance", value: "\(viewModel.balancePercentage)%")
                    StatMiniPill(label: "Streak", value: "\(viewModel.state.streakDays)d")
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 12)
            }
        }
    }

    private func moodEmoji(_ mood: MoodState) -> String {
        switch mood {
        case .serene: return "🌤"
        case .calm: return "🍃"
        case .neutral: return "⚖️"
        case .anxious: return "⚡"
        case .overwhelmed: return "🌊"
        case .joyful: return "☀️"
        case .focused: return "🎯"
        case .exhausted: return "🌙"
        }
    }
}

struct StatMiniPill: View {
    let label: String
    let value: String

    var body: some View {
        HStack(spacing: 4) {
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(RoundedRectangle(cornerRadius: 6).fill(Color.secondary.opacity(0.1)))
        .frame(maxWidth: .infinity)
    }
}
#endif
