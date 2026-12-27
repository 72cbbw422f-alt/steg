import SwiftUI
import Charts

@main
struct StegApp: App {
    var body: some Scene { WindowGroup { StepDashboardView() } }
}

struct StepDashboardView: View {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var steps = StepHealthStore()
    @AppStorage("dailyStepGoal", store: StepHealthStore.sharedDefaults) private var dailyGoal = 10_000
    private var progress: Double { min(Double(steps.todaySteps) / Double(max(dailyGoal, 1)), 1) }

    var body: some View {
        ZStack {
            Color(red: 0.008, green: 0.025, blue: 0.055).ignoresSafeArea()
            ScrollView {
                VStack(spacing: 28) {
                    HStack {
                        Text("STEG").font(.system(size: 18, weight: .bold, design: .rounded)).tracking(3)
                        Spacer()
                        Image(systemName: "figure.walk").foregroundStyle(Color(red: 0.04, green: 0.78, blue: 0.98))
                    }.foregroundStyle(.white)
                    VStack(spacing: 12) {
                        ZStack {
                            Circle().stroke(.white.opacity(0.09), lineWidth: 13)
                            Circle().trim(from: 0, to: progress)
                                .stroke(AngularGradient(colors: [Color(red: 0.04, green: 0.78, blue: 0.98), Color(red: 0.02, green: 0.38, blue: 0.78)], center: .center), style: StrokeStyle(lineWidth: 13, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                            VStack(spacing: 4) {
                                Text(steps.todaySteps.formatted())
                                    .font(.system(size: 43, weight: .bold, design: .rounded).monospacedDigit())
                                    .contentTransition(.numericText())
                                Text("TODAY'S STEPS").font(.caption.weight(.semibold))
                                    .tracking(2).foregroundStyle(.white.opacity(0.55))
                            }.foregroundStyle(.white)
                        }.frame(width: 230, height: 230)
                        Text("\(max(dailyGoal - steps.todaySteps, 0).formatted()) steps left")
                            .font(.headline).foregroundStyle(.white.opacity(0.8))
                        Text(steps.lastUpdated.map {
                            "Last checked at \($0.formatted(date: .omitted, time: .shortened))"
                        } ?? "Checking Apple Health…")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.45))
                    }.padding(.vertical, 18)
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("DAILY GOAL").font(.caption.weight(.bold)).tracking(1.5)
                            Spacer()
                            Text(dailyGoal.formatted()).monospacedDigit()
                        }.foregroundStyle(.white.opacity(0.7))
                        Slider(value: Binding(
                            get: { Double(dailyGoal) },
                            set: { dailyGoal = Int($0) }
                        ), in: 2_000...20_000, step: 500).tint(Color(red: 0.04, green: 0.78, blue: 0.98))
                    }.padding(18).background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 22))
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Text("LAST 7 DAYS").font(.caption.weight(.bold)).tracking(1.5)
                            Spacer()
                            Text("\(steps.weekSteps.reduce(0) { $0 + $1.steps }.formatted()) steps")
                                .font(.caption).foregroundStyle(.white.opacity(0.65))
                        }
                        if steps.weekSteps.isEmpty {
                            Text("Your 7-day history will appear here once Apple Health is connected.")
                                .font(.subheadline).foregroundStyle(.white.opacity(0.55))
                                .frame(maxWidth: .infinity, minHeight: 110, alignment: .center)
                        } else {
                            Chart(steps.weekSteps) { day in
                                BarMark(
                                    x: .value("Day", day.date, unit: .day),
                                    y: .value("Steps", day.steps)
                                )
                                .foregroundStyle(Color(red: 0.04, green: 0.78, blue: 0.98).gradient)
                                .cornerRadius(5)
                            }
                            .chartXAxis {
                                AxisMarks(values: .stride(by: .day)) { value in
                                    AxisValueLabel(format: .dateTime.weekday(.narrow), centered: true)
                                        .foregroundStyle(.white.opacity(0.6))
                                }
                            }
                            .chartYAxis(.hidden)
                            .frame(height: 130)
                        }
                    }
                    .padding(18)
                    .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 22))
                    Button { Task { await steps.requestAccess() } } label: {
                        Label("Connect Apple Health", systemImage: "heart.text.square")
                            .font(.headline).frame(maxWidth: .infinity).padding()
                            .background(Color(red: 0.04, green: 0.78, blue: 0.98), in: RoundedRectangle(cornerRadius: 18))
                            .foregroundStyle(.black)
                    }
                }.padding(22)
            }
        }
        .preferredColorScheme(.dark)
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }

            steps.startObservingSteps()
            steps.refreshToday()
            steps.refreshWeek()

            // Keep the displayed total aligned with the user's local calendar day,
            // even if the app remains open across midnight.
            while !Task.isCancelled {
                let now = Date()
                let nextDay = Calendar.current.date(
                    byAdding: .day,
                    value: 1,
                    to: Calendar.current.startOfDay(for: now)
                ) ?? now.addingTimeInterval(86_400)
                let delay = max(nextDay.timeIntervalSinceNow + 5, 1)

                do {
                    try await Task.sleep(for: .seconds(delay))
                } catch {
                    break
                }

                guard !Task.isCancelled else { break }
                steps.refreshToday()
                steps.refreshWeek()
            }
        }
    }
}
