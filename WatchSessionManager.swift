// MindGarden — WatchSessionManager.swift
// WatchConnectivity bridge between iPhone and Apple Watch

#if !os(watchOS)
import Foundation
import WatchConnectivity
import Combine

// MARK: - Watch Session Manager (Phone side)

public final class WatchSessionManager: NSObject, ObservableObject {
    public static let shared = WatchSessionManager()

    @Published public var isWatchReachable: Bool = false
    @Published public var lastWatchMessage: [String: Any] = [:]

    // Callbacks
    public var onMoodReceived: ((MoodState, Double) -> Void)?
    public var onHeartRateSpike: ((Double) -> Void)?
    public var onFocusEvent: ((WatchMessage.MessageType) -> Void)?

    private override init() {
        super.init()
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    // MARK: - Send State to Watch

    public func sendStateToWatch(state: EcosystemState) {
        guard WCSession.default.isReachable else { return }

        let encoder = JSONEncoder()
        guard let data = try? encoder.encode(state) else { return }

        let message: [String: Any] = [
            WatchMessage.Keys.type: WatchMessage.MessageType.stateResponse.rawValue,
            "state_data": data,
            WatchMessage.Keys.timestamp: Date().timeIntervalSince1970
        ]
        WCSession.default.sendMessage(message, replyHandler: nil, errorHandler: nil)
    }

    // MARK: - Send Focus State

    public func sendFocusState(isActive: Bool, progress: Double, timeRemaining: Int) {
        guard WCSession.default.isReachable else { return }

        let message: [String: Any] = [
            WatchMessage.Keys.type: isActive ? WatchMessage.MessageType.focusStart.rawValue
                                             : WatchMessage.MessageType.focusEnd.rawValue,
            "progress": progress,
            "time_remaining": timeRemaining
        ]
        WCSession.default.sendMessage(message, replyHandler: nil, errorHandler: nil)
    }

    // MARK: - Update Application Context (non-realtime sync)

    public func updateApplicationContext(state: EcosystemState) {
        guard WCSession.default.activationState == .activated else { return }
        let encoder = JSONEncoder()
        guard let data = try? encoder.encode(state) else { return }
        try? WCSession.default.updateApplicationContext(["state": data])
    }
}

// MARK: - WCSessionDelegate

extension WatchSessionManager: WCSessionDelegate {
    public func session(_ session: WCSession,
                        activationDidCompleteWith activationState: WCSessionActivationState,
                        error: Error?) {
        DispatchQueue.main.async {
            self.isWatchReachable = (activationState == .activated && session.isReachable)
        }
    }

    public func sessionReachabilityDidChange(_ session: WCSession) {
        DispatchQueue.main.async {
            self.isWatchReachable = session.isReachable
        }
    }

    public func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        DispatchQueue.main.async {
            self.lastWatchMessage = message
            self.processIncomingMessage(message)
        }
    }

    public func session(_ session: WCSession,
                        didReceiveMessage message: [String: Any],
                        replyHandler: @escaping ([String: Any]) -> Void) {
        DispatchQueue.main.async {
            self.processIncomingMessage(message)
        }
        // Reply with current state
        let state = PersistenceService.shared.loadState()
        let encoder = JSONEncoder()
        if let data = try? encoder.encode(state) {
            replyHandler(["state": data])
        }
    }

    private func processIncomingMessage(_ message: [String: Any]) {
        guard let typeRaw = message[WatchMessage.Keys.type] as? String,
              let type = WatchMessage.MessageType(rawValue: typeRaw) else { return }

        switch type {
        case .moodUpdate:
            if let moodRaw = message[WatchMessage.Keys.mood] as? String,
               let mood = MoodState(rawValue: moodRaw),
               let intensity = message[WatchMessage.Keys.intensity] as? Double {
                onMoodReceived?(mood, intensity)
            }

        case .heartRateSpike:
            if let bpm = message[WatchMessage.Keys.heartRate] as? Double {
                onHeartRateSpike?(bpm)
            }

        case .focusStart, .focusEnd, .breathComplete:
            onFocusEvent?(type)

        case .stateRequest:
            let state = PersistenceService.shared.loadState()
            sendStateToWatch(state: state)

        default: break
        }
    }

    // Required iOS methods
    #if os(iOS)
    public func sessionDidBecomeInactive(_ session: WCSession) {}
    public func sessionDidDeactivate(_ session: WCSession) {
        WCSession.default.activate()
    }
    #endif
}
#endif
