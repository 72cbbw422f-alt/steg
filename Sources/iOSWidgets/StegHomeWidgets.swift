import SwiftUI
import WidgetKit

private struct StegHomeEntry: TimelineEntry {
    let date: Date
    let steps: Int
    let goal: Int
}

private struct StegHomeProvider: TimelineProvider {
    private let defaults = UserDefaults(suiteName: "group.se.steg.shared")

    func placeholder(in context: Context) -> StegHomeEntry {
        StegHomeEntry(date: .now, steps: 6_420, goal: 10_000)
    }

    func getSnapshot(in context: Context, completion: @escaping (StegHomeEntry) -> Void) {
        completion(makeEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StegHomeEntry>) -> Void) {
        let entry = makeEntry()
        let next = Calendar.current.date(byAdding: .minute, value: 20, to: .now) ?? .now.addingTimeInterval(1_200)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }

    private func makeEntry() -> StegHomeEntry {
        let savedDate = defaults?.object(forKey: "cachedStepsUpdatedAt") as? Date
        let isToday = savedDate.map { Calendar.current.isDateInToday($0) } ?? false
        let steps = isToday ? (defaults?.integer(forKey: "cachedTodaySteps") ?? 0) : 0
        let goal = max(defaults?.integer(forKey: "dailyStepGoal") ?? 10_000, 1)
        return StegHomeEntry(date: .now, steps: steps, goal: goal)
    }
}

private struct StegHomeWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: StegHomeEntry

    private var progress: Double {
        min(Double(entry.steps) / Double(max(entry.goal, 1)), 1)
    }

    var body: some View {
        switch family {
        case .systemSmall:
            VStack(alignment: .leading, spacing: 8) {
                Label("TODAY'S STEPS", systemImage: "figure.walk")
                    .font(.caption.weight(.bold)).foregroundStyle(.secondary)
                Spacer(minLength: 0)
                Text(entry.steps.formatted())
                    .font(.system(size: 32, weight: .bold, design: .rounded).monospacedDigit())
                    .minimumScaleFactor(0.65).lineLimit(1)
                ProgressView(value: progress).tint(Color(red: 0.04, green: 0.78, blue: 0.98))
                Text("\(Int(progress * 100))% of your goal")
                    .font(.caption2).foregroundStyle(.secondary)
            }
            .padding()
            .containerBackground(Color(red: 0.008, green: 0.025, blue: 0.055), for: .widget)
        case .systemMedium:
            HStack(spacing: 18) {
                ZStack {
                    Circle().stroke(.white.opacity(0.12), lineWidth: 9)
                    Circle().trim(from: 0, to: progress)
                        .stroke(LinearGradient(colors: [Color(red: 0.04, green: 0.78, blue: 0.98), Color(red: 0.02, green: 0.38, blue: 0.78)], startPoint: .top, endPoint: .bottom), style: StrokeStyle(lineWidth: 9, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Image(systemName: "figure.walk").font(.title2).foregroundStyle(Color(red: 0.04, green: 0.78, blue: 0.98))
                }
                .frame(width: 76, height: 76)
                VStack(alignment: .leading, spacing: 6) {
                    Text("TODAY'S STEPS").font(.caption.weight(.bold)).tracking(1.2).foregroundStyle(.secondary)
                    Text(entry.steps.formatted())
                        .font(.system(size: 34, weight: .bold, design: .rounded).monospacedDigit())
                    Text("\(max(entry.goal - entry.steps, 0).formatted()) steps left")
                        .font(.caption).foregroundStyle(.secondary)
                    ProgressView(value: progress).tint(Color(red: 0.04, green: 0.78, blue: 0.98))
                }
                Spacer(minLength: 0)
            }
            .padding()
            .containerBackground(Color(red: 0.008, green: 0.025, blue: 0.055), for: .widget)
        case .accessoryCircular:
            Gauge(value: progress) {
                Image(systemName: "figure.walk")
            } currentValueLabel: {
                Text(entry.steps.formatted(.number.notation(.compactName)))
                    .font(.system(.caption2, design: .rounded).weight(.bold))
            }
            .gaugeStyle(.accessoryCircular)
            .tint(Color(red: 0.04, green: 0.78, blue: 0.98))
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 3) {
                Text("\(entry.steps.formatted()) steps").font(.headline)
                ProgressView(value: progress).tint(Color(red: 0.04, green: 0.78, blue: 0.98))
                Text("\(Int(progress * 100))% of \(entry.goal.formatted())")
                    .font(.caption2).foregroundStyle(.secondary)
            }
        case .accessoryInline:
            Label("\(entry.steps.formatted()) steps", systemImage: "figure.walk")
        default:
            Text(entry.steps.formatted())
        }
    }
}

struct StegHomeWidget: Widget {
    let kind = "StegHomeWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: StegHomeProvider()) { entry in
            StegHomeWidgetView(entry: entry)
        }
        .configurationDisplayName("Steg")
        .description("Today's step count and progress toward your daily goal.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

@main
struct StegHomeWidgetBundle: WidgetBundle {
    var body: some Widget {
        StegHomeWidget()
    }
}
