import Foundation
import Combine
import HealthKit
import WidgetKit

struct DailyStepCount: Identifiable {
    let date: Date
    let steps: Int
    var id: Date { date }
}

@MainActor
final class StepHealthStore: ObservableObject {
    static let sharedDefaults = UserDefaults(suiteName: "group.se.steg.shared")!

    @Published private(set) var todaySteps: Int = 0
    @Published private(set) var isAvailable = HKHealthStore.isHealthDataAvailable()
    @Published private(set) var lastUpdated: Date?
    @Published private(set) var weekSteps: [DailyStepCount] = []

    private let healthStore = HKHealthStore()
    private let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount)!
    private var observerQuery: HKObserverQuery?

    func requestAccess() async {
        guard isAvailable else { return }
        do {
            try await healthStore.requestAuthorization(toShare: [], read: [stepType])
            refreshToday()
            refreshWeek()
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

    func refreshWeek() {
        guard isAvailable else { return }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        guard let start = calendar.date(byAdding: .day, value: -6, to: today) else { return }
        let predicate = HKQuery.predicateForSamples(
            withStart: start,
            end: Date(),
            options: .strictStartDate
        )
        var interval = DateComponents()
        interval.day = 1
        let query = HKStatisticsCollectionQuery(
            quantityType: stepType,
            quantitySamplePredicate: predicate,
            options: .cumulativeSum,
            anchorDate: start,
            intervalComponents: interval
        )
        query.initialResultsHandler = { [weak self] _, collection, error in
            guard error == nil, let collection else { return }
            var values: [DailyStepCount] = []
            collection.enumerateStatistics(from: start, to: Date()) { statistics, _ in
                let count = Int((statistics.sumQuantity()?.doubleValue(for: .count()) ?? 0).rounded())
                values.append(DailyStepCount(date: statistics.startDate, steps: count))
            }
            Task { @MainActor [weak self] in
                self?.weekSteps = values
            }
        }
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
        ) { [weak self] _, statistics, error in
            Task { @MainActor in
                guard let self else {
                    completion?()
                    return
                }
                guard error == nil else {
                    completion?()
                    return
                }
                let count = Int((statistics?.sumQuantity()?.doubleValue(for: .count()) ?? 0).rounded())
                let updatedAt = Date()
                self.todaySteps = count
                self.lastUpdated = updatedAt
                Self.sharedDefaults.set(count, forKey: "cachedTodaySteps")
                Self.sharedDefaults.set(updatedAt, forKey: "cachedStepsUpdatedAt")
                WidgetCenter.shared.reloadAllTimelines()
                self.refreshWeek()
                completion?()
            }
        }
        healthStore.execute(query)
    }
}
