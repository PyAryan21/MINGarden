// MindGarden — AudioEngine.swift
// Procedural ambient soundscape engine.
// Fades between layered audio tracks based on weather + mood state.
// Uses AVAudioEngine nodes for real-time volume control (no file I/O stalls).

import AVFoundation
import Combine

// MARK: - Audio Layer

struct AudioLayer {
    let node: AVAudioPlayerNode
    let fileName: String   // e.g. "rain_light", "wind_gentle", "birds_morning"
    let format: String     // "mp3" or "wav" or "m4a"
    var targetVolume: Float = 0.0
    var currentVolume: Float = 0.0
}

// MARK: - Audio Engine

public final class AudioEngine: ObservableObject {
    public static let shared = AudioEngine()

    @Published public var isMuted: Bool = false
    @Published public var masterVolume: Float = 0.8
    @Published public var currentAmbience: String = "Silence"

    private let engine = AVAudioEngine()
    private var players: [String: AVAudioPlayerNode] = [:]
    private var buffers: [String: AVAudioPCMBuffer] = [:]
    private var volumes: [String: Float] = [:]
    private var targets: [String: Float] = [:]
    private var fadeTimer: AnyCancellable?

    // Layer names — match your audio asset filenames
    private let layers = [
        "rain_light", "rain_heavy", "thunder",
        "wind_soft", "wind_strong",
        "birds_morning", "crickets_night",
        "water_stream", "leaves_rustle",
        "fire_crackle", "snow_ambience"
    ]

    private init() {
        setupEngine()
        startFadeLoop()
    }

    // MARK: - Setup

    private func setupEngine() {
        #if !os(watchOS)
        do {
            #if os(iOS)
            try AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
            #endif

            for name in layers {
                let node = AVAudioPlayerNode()
                engine.attach(node)
                engine.connect(node, to: engine.mainMixerNode, format: nil)
                players[name] = node
                volumes[name] = 0.0
                targets[name] = 0.0
                // Load buffer if asset exists
                if let url = Bundle.main.url(forResource: name, withExtension: "m4a"),
                   let file = try? AVAudioFile(forReading: url),
                   let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat,
                                                  frameCapacity: AVAudioFrameCount(file.length)) {
                    try? file.read(into: buffer)
                    buffers[name] = buffer
                    node.scheduleBuffer(buffer, at: nil, options: .loops)
                }
            }

            try engine.start()
        } catch {
            print("[AudioEngine] Setup failed: \(error)")
        }
        #endif
    }

    // MARK: - Mood / Weather Driven Mix

    public func updateMix(weather: WeatherState, mood: MoodState) {
        guard !isMuted else { silenceAll(); return }

        let rain = Float(weather.rainIntensity)
        let wind = Float(weather.windStrength)
        let cloud = Float(weather.cloudCoverage)
        let sun = Float(weather.sunIntensity)
        let fog = Float(weather.fogDensity)
        let lightning = Float(weather.lightningProbability)

        // Rain layers
        targets["rain_light"]  = min(1.0, rain * 1.2)
        targets["rain_heavy"]  = max(0, (rain - 0.5) * 2.0)
        targets["thunder"]     = lightning * 0.6

        // Wind
        targets["wind_soft"]   = min(1.0, wind * 1.5) * max(0, 1 - rain)
        targets["wind_strong"] = max(0, (wind - 0.4) * 2.0)

        // Birds — only in clear, daytime conditions
        let hour = Float(Calendar.current.component(.hour, from: Date()))
        let isDaytime = hour >= 6 && hour < 20
        targets["birds_morning"] = isDaytime ? sun * max(0, 1 - cloud) * 0.7 : 0

        // Crickets — evening/night
        targets["crickets_night"] = (1 - sun) * 0.6

        // Stream — calm + serene moods
        let isCalm = mood == .serene || mood == .calm
        targets["water_stream"] = isCalm ? 0.45 * (1 - rain) : 0

        // Leaves rustle
        targets["leaves_rustle"] = wind * 0.4 * max(0, 1 - rain * 0.7)

        // Snow ambience (exhausted + winter theme context)
        targets["snow_ambience"] = mood == .exhausted ? fog * 0.5 : 0

        // Label current ambience
        currentAmbience = describeAmbience(rain: rain, wind: wind, sun: sun)

        applyVolumes()
    }

    private func describeAmbience(rain: Float, wind: Float, sun: Float) -> String {
        if rain > 0.7 { return "Heavy Storm" }
        if rain > 0.3 { return "Gentle Rain" }
        if wind > 0.6 { return "Windy Clearing" }
        if sun > 0.7 { return "Peaceful Meadow" }
        return "Quiet Garden"
    }

    // MARK: - Volume Fade Loop (60fps smooth)

    private func startFadeLoop() {
        fadeTimer = Timer
            .publish(every: 1.0 / 30.0, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in self?.tickFade() }
    }

    private func tickFade() {
        let speed: Float = 0.015
        for name in layers {
            guard let player = players[name] else { continue }
            let target = (targets[name] ?? 0) * masterVolume
            var current = volumes[name] ?? 0
            current += (target - current) * speed * 3
            volumes[name] = current
            player.volume = current
            if current > 0.001 && !player.isPlaying {
                player.play()
            }
        }
    }

    private func applyVolumes() {
        for name in layers {
            players[name]?.volume = (volumes[name] ?? 0) * masterVolume
        }
    }

    private func silenceAll() {
        for name in layers { targets[name] = 0 }
    }

    // MARK: - Controls

    public func toggleMute() {
        isMuted.toggle()
        if isMuted { silenceAll() }
    }

    public func setMasterVolume(_ vol: Float) {
        masterVolume = max(0, min(1, vol))
    }

    // MARK: - Focus Session Sounds

    public func playFocusStartChime() {
        #if !os(watchOS)
        AudioServicesPlaySystemSound(1054)  // "Bloom" system sound
        #endif
    }

    public func playFocusCompleteChime() {
        #if !os(watchOS)
        AudioServicesPlaySystemSound(1025)  // "Glass" system sound
        #endif
    }

    public func playInsightChime() {
        #if !os(watchOS)
        AudioServicesPlaySystemSound(1016)
        #endif
    }
}

#if canImport(AudioToolbox)
import AudioToolbox
#endif
