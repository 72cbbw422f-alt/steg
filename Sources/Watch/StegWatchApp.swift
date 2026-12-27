import SwiftUI

private enum StegWatchPalette {
    static let background = Color(red: 0.008, green: 0.025, blue: 0.055)
    static let ringTrack = Color.white.opacity(0.13)
    static let accent = Color(red: 0.04, green: 0.78, blue: 0.98)
    static let accentSecondary = Color(red: 0.02, green: 0.38, blue: 0.78)
}

@main
struct StegWatchApp: App {
    var body: some Scene {
        WindowGroup { WatchStepView() }
    }
}

struct WatchStepView: View {
    @StateObject private var steps = StepHealthStore()
    @AppStorage("dailyStepGoal", store: StepHealthStore.sharedDefaults) private var dailyGoal = 10_000

    private var progress: Double {
        min(Double(steps.todaySteps) / Double(max(dailyGoal, 1)), 1)
    }

    private var remainingSteps: Int {
        max(dailyGoal - steps.todaySteps, 0)
    }

    var body: some View {
        ZStack {
            StegWatchPalette.background.ignoresSafeArea()

            GeometryReader { geometry in
                let diameter = min(geometry.size.width, geometry.size.height) - 12

                ZStack {
                    Circle()
                        .stroke(StegWatchPalette.ringTrack, lineWidth: 10)

                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(
                            AngularGradient(
                                colors: [StegWatchPalette.accent, StegWatchPalette.accentSecondary],
                                center: .center,
                                startAngle: .degrees(-90),
                                endAngle: .degrees(270)
                            ),
                            style: StrokeStyle(lineWidth: 10, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .animation(.easeInOut(duration: 0.6), value: progress)

                    VStack(spacing: 4) {
                        Text("TODAY'S STEPS")
                            .font(.system(size: 9, weight: .bold, design: .rounded))
                            .tracking(1.6)
                            .foregroundStyle(.secondary)

                        Text(steps.todaySteps.formatted())
                            .font(.system(size: 29, weight: .bold, design: .rounded).monospacedDigit())
                            .minimumScaleFactor(0.65)
                            .lineLimit(1)
                            .contentTransition(.numericText())

                        Text("STEPS")
                            .font(.system(size: 9, weight: .semibold))
                            .tracking(1.3)
                            .foregroundStyle(StegWatchPalette.accent)

                        Text(remainingSteps == 0 ? "GOAL REACHED" : "\(remainingSteps.formatted()) LEFT")
                            .font(.system(size: 9, weight: .medium, design: .rounded))
                            .foregroundStyle(.secondary)
                            .padding(.top, 2)
                    }
                    .padding(22)
                }
                .frame(width: diameter, height: diameter)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .task {
            await steps.requestAccess()
            steps.startObservingSteps()
        }
    }
}
