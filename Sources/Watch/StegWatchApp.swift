import SwiftUI

@main
struct StegWatchApp: App {
    var body: some Scene { WindowGroup { WatchStepView() } }
}

struct WatchStepView: View {
    @StateObject private var steps = StepHealthStore()
    @AppStorage("dailyStepGoal", store: StepHealthStore.sharedDefaults) private var dailyGoal = 10_000
    private var progress: Double { min(Double(steps.todaySteps) / Double(max(dailyGoal, 1)), 1) }

    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle().stroke(.white.opacity(0.12), lineWidth: 9)
                Circle().trim(from: 0, to: progress)
                    .stroke(.orange, style: StrokeStyle(lineWidth: 9, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 2) {
                    Text(steps.todaySteps.formatted())
                        .font(.system(size: 27, weight: .bold, design: .rounded).monospacedDigit())
                        .minimumScaleFactor(0.65).lineLimit(1)
                    Text("STEG").font(.system(size: 9, weight: .bold))
                        .tracking(1.5).foregroundStyle(.secondary)
                }
            }.frame(width: 112, height: 112)
            Text("\(Int(progress * 100))% av dagsmålet")
                .font(.caption2).foregroundStyle(.secondary)
            Button("Uppdatera") { Task { await steps.refreshToday() } }.tint(.orange)
        }
        .task { await steps.requestAccess(); steps.startObservingSteps() }
    }
}
