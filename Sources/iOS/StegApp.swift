import SwiftUI

@main
struct StegApp: App {
    var body: some Scene { WindowGroup { StepDashboardView() } }
}

struct StepDashboardView: View {
    @StateObject private var steps = StepHealthStore()
    @AppStorage("dailyStepGoal", store: StepHealthStore.sharedDefaults) private var dailyGoal = 10_000
    private var progress: Double { min(Double(steps.todaySteps) / Double(max(dailyGoal, 1)), 1) }

    var body: some View {
        ZStack {
            Color(red: 0.035, green: 0.055, blue: 0.085).ignoresSafeArea()
            ScrollView {
                VStack(spacing: 28) {
                    HStack {
                        Text("STEG").font(.system(size: 18, weight: .bold, design: .rounded)).tracking(3)
                        Spacer()
                        Image(systemName: "figure.walk").foregroundStyle(Color.orange)
                    }.foregroundStyle(.white)
                    VStack(spacing: 12) {
                        ZStack {
                            Circle().stroke(.white.opacity(0.09), lineWidth: 13)
                            Circle().trim(from: 0, to: progress)
                                .stroke(AngularGradient(colors: [.orange, Color(red: 1, green: 0.78, blue: 0.35)], center: .center), style: StrokeStyle(lineWidth: 13, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                            VStack(spacing: 4) {
                                Text(steps.todaySteps.formatted())
                                    .font(.system(size: 43, weight: .bold, design: .rounded).monospacedDigit())
                                    .contentTransition(.numericText())
                                Text("STEG IDAG").font(.caption.weight(.semibold))
                                    .tracking(2).foregroundStyle(.white.opacity(0.55))
                            }.foregroundStyle(.white)
                        }.frame(width: 230, height: 230)
                        Text("\(max(dailyGoal - steps.todaySteps, 0).formatted()) steg kvar")
                            .font(.headline).foregroundStyle(.white.opacity(0.8))
                    }.padding(.vertical, 18)
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("DAGLIGT MÅL").font(.caption.weight(.bold)).tracking(1.5)
                            Spacer()
                            Text(dailyGoal.formatted()).monospacedDigit()
                        }.foregroundStyle(.white.opacity(0.7))
                        Slider(value: Binding(
                            get: { Double(dailyGoal) },
                            set: { dailyGoal = Int($0) }
                        ), in: 2_000...20_000, step: 500).tint(.orange)
                    }.padding(18).background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 22))
                    Button { Task { await steps.requestAccess() } } label: {
                        Label("Anslut Apple Hälsa", systemImage: "heart.text.square")
                            .font(.headline).frame(maxWidth: .infinity).padding()
                            .background(Color.orange, in: RoundedRectangle(cornerRadius: 18))
                            .foregroundStyle(.black)
                    }
                }.padding(22)
            }
        }.preferredColorScheme(.dark).task { await steps.refreshToday() }
    }
}
