import Foundation
import Combine
import HealthKit

@MainActor
final class StepHealthStore: ObservableObject {
    @Published private(set) var todaySteps: Int = 0
    @Published private(set) var isAvailable = HKHealthStore.isHealthDataAvailable()
    @Published private(set) var lastUpdated: Date?
    private let healthStore = HKHealthStore()
    private let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount)!

    func requestAccess() async {
        guard isAvailable else { return }
        do {
            try await healthStore.requestAuthorization(toShare: [], read: [stepType])
            await refreshToday()
        } catch {
            // The UI can offer another attempt; HealthKit does not reveal read denial directly.
        }
    }

    func refreshToday() async {
        guard isAvailable else { return }
        let start = Calendar.current.startOfDay(for: Date())
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date(), options: .strictStartDate)
        let query = HKStatisticsQuery(quantityType: stepType, quantitySamplePredicate: predicate, options: .cumulativeSum) { [weak self] _, statistics, _ in
            let count = statistics?.sumQuantity()?.doubleValue(for: .count()) ?? 0
            Task { @MainActor in
                self?.todaySteps = Int(count.rounded())
                self?.lastUpdated = Date()
            }
        }
        healthStore.execute(query)
    }
}
