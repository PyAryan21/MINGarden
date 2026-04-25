// MindGarden — HealthKitService.swift
// Heart rate monitoring and HRV for stress correlation

#if canImport(HealthKit)
import HealthKit
import Foundation

public final class HealthKitService: ObservableObject {
    public static let shared = HealthKitService()
    private let store = HKHealthStore()

    @Published public var isAuthorized: Bool = false
    @Published public var currentHeartRate: Double? = nil
    @Published public var restingHeartRate: Double? = nil
    @Published public var hrv: Double? = nil

    public var onHeartRateUpdate: ((Double) -> Void)?
    private var heartRateQuery: HKAnchoredObjectQuery?

    private init() {}

    // MARK: - Authorization

    public func requestAuthorization() {
        guard HKHealthStore.isHealthDataAvailable() else { return }
        var readTypes = Set<HKObjectType>()
        [HKQuantityTypeIdentifier.heartRate,
         .restingHeartRate,
         .heartRateVariabilitySDNN].compactMap { HKObjectType.quantityType(forIdentifier: $0) }
                                    .forEach { readTypes.insert($0) }

        store.requestAuthorization(toShare: nil, read: readTypes) { [weak self] granted, _ in
            DispatchQueue.main.async {
                self?.isAuthorized = granted
                if granted {
                    self?.startMonitoring()
                    self?.fetchRestingHeartRate()
                    self?.fetchLatestHRV()
                }
            }
        }
    }

    // MARK: - Live Heart Rate Monitor

    private func startMonitoring() {
        guard let hrType = HKObjectType.quantityType(forIdentifier: .heartRate) else { return }
        let predicate = HKQuery.predicateForSamples(withStart: Date().addingTimeInterval(-300), end: nil)
        let query = HKAnchoredObjectQuery(type: hrType, predicate: predicate, anchor: nil, limit: HKObjectQueryNoLimit) { [weak self] _, samples, _, _, _ in
            self?.processHeartRateSamples(samples)
        }
        query.updateHandler = { [weak self] _, samples, _, _, _ in
            self?.processHeartRateSamples(samples)
        }
        store.execute(query)
        heartRateQuery = query
    }

    private func processHeartRateSamples(_ samples: [HKSample]?) {
        guard let latest = (samples as? [HKQuantitySample])?.sorted(by: { $0.startDate < $1.startDate }).last else { return }
        let bpm = latest.quantity.doubleValue(for: HKUnit(from: "count/min"))
        DispatchQueue.main.async {
            self.currentHeartRate = bpm
            self.onHeartRateUpdate?(bpm)
        }
    }

    // MARK: - Resting Heart Rate

    private func fetchRestingHeartRate() {
        guard let type = HKObjectType.quantityType(forIdentifier: .restingHeartRate) else { return }
        let query = HKSampleQuery(sampleType: type, predicate: nil, limit: 1,
            sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)]) { [weak self] _, samples, _ in
            guard let s = samples?.first as? HKQuantitySample else { return }
            DispatchQueue.main.async { self?.restingHeartRate = s.quantity.doubleValue(for: HKUnit(from: "count/min")) }
        }
        store.execute(query)
    }

    // MARK: - HRV

    private func fetchLatestHRV() {
        guard let type = HKObjectType.quantityType(forIdentifier: .heartRateVariabilitySDNN) else { return }
        let query = HKSampleQuery(sampleType: type, predicate: nil, limit: 1,
            sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)]) { [weak self] _, samples, _ in
            guard let s = samples?.first as? HKQuantitySample else { return }
            DispatchQueue.main.async { self?.hrv = s.quantity.doubleValue(for: .secondUnit(with: .milli)) }
        }
        store.execute(query)
    }

    // MARK: - Derived Stress Score (0=calm, 1=stressed)

    public var derivedStressScore: Double {
        var score = 0.5
        if let rhr = restingHeartRate {
            score = score * 0.6 + max(0, min(1, (rhr - 50) / 50)) * 0.4
        }
        if let hrv = hrv {
            let lowHRV = max(0, min(1, 1.0 - (hrv - 10) / 100))
            score = score * 0.6 + lowHRV * 0.4
        }
        return max(0, min(1, score))
    }
}
#else
// Non-HealthKit stub (macOS without entitlement)
public final class HealthKitService: ObservableObject {
    public static let shared = HealthKitService()
    @Published public var isAuthorized: Bool = false
    @Published public var currentHeartRate: Double? = nil
    public var onHeartRateUpdate: ((Double) -> Void)?
    private init() {}
    public func requestAuthorization() {}
    public var derivedStressScore: Double { 0.3 }
}
#endif
