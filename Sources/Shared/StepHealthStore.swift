import Foundation
import Combine
import HealthKit
import WidgetKit

@MainActor
final class StepHealthStore: ObservableObject {
    static let sharedDefaults = UserDefaults(suiteName: "group.se.steg.shared")!

    @Published private(set) var todaySteps: Int = 0
    @Published private(set) var isAvailable = HKHealthStore.isHealthDataAvailable()
    @Published private(set) var lastUpdated: Date?

    private let healthStore = HKHealthStore()
    private let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount)!
    private var observerQuery: HKObserverQuery?

    func requestAccess() async {
        guard isAvailable else { return }
        do {
            try await healthStore.requestAuthorization(toShare: [], read: [stepType])
            await refreshToday()
        } catch {
            // HealthKit intentionally does not disclose whether read access was denied.
        }
    }

    func startObservingSteps() {
        guard isAvailable, observerQuery == nil else { return }

        healthStore.enableBackgroundDelivery(for: stepType, frequency: .hourly) { _, _ in }
        let query = HKObserverQuery(sampleType: stepType, predicate: nil) { [weak self] _, completionHandler, _ in
            Task { @MainActor [weak self] in
                self?.refreshToday(completion: completionHandler)
            }
        }
        observerQuery = query
        healthStore.execute(query)
    }

    func refreshToday(completion: (() -> Void)? = nil) {
        guard isAvailable else {
            completion?()
            return
        }
        let start = Calendar.current.startOfDay(for: Date())
        let predicate = HKQuery.predicateForSamples(
            withStart: start,
            end: Date(),
            options: .strictStartDate
        )
        let query = HKStatisticsQuery(
            quantityType: stepType,
            quantitySamplePredicate: predicate,
            options: .cumulativeSum
        ) { [weak self] _, statistics, _ in
            let count = Int((statistics?.sumQuantity()?.doubleValue(for: .count()) ?? 0).rounded())
            Task { @MainActor in
                guard let self else {
                    completion?()
                    return
                }
                self.todaySteps = count
                self.lastUpdated = Date()
                Self.sharedDefaults.set(count, forKey: "cachedTodaySteps")
                Self.sharedDefaults.set(Date(), forKey: "cachedStepsUpdatedAt")
                WidgetCenter.shared.reloadAllTimelines()
                completion?()
            }
        }
        healthStore.execute(query)
    }
}
