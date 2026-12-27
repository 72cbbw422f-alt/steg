import SwiftUI
import WidgetKit

private struct StegEntry: TimelineEntry {
    let date: Date
    let steps: Int
    let goal: Int
}

private struct StegProvider: TimelineProvider {
    private let defaults = UserDefaults(suiteName: "group.se.steg.shared")

    func placeholder(in context: Context) -> StegEntry {
        StegEntry(date: .now, steps: 6_420, goal: 10_000)
    }

    func getSnapshot(in context: Context, completion: @escaping (StegEntry) -> Void) {
        completion(makeEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StegEntry>) -> Void) {
        let entry = makeEntry()
        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 20, to: .now) ?? .now.addingTimeInterval(1_200)
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }

    private func makeEntry() -> StegEntry {
        let defaults = defaults
        let savedDate = defaults?.object(forKey: "cachedStepsUpdatedAt") as? Date
        let isToday = savedDate.map { Calendar.current.isDateInToday($0) } ?? false
        let steps = isToday ? (defaults?.integer(forKey: "cachedTodaySteps") ?? 0) : 0
        let goal = max(defaults?.integer(forKey: "dailyStepGoal") ?? 10_000, 1)
        return StegEntry(date: .now, steps: steps, goal: goal)
    }
}

private struct StegComplicationView: View {
    @Environment(\.widgetFamily) private var family
    let entry: StegEntry

    private var progress: Double {
        min(Double(entry.steps) / Double(max(entry.goal, 1)), 1)
    }

    var body: some View {
        switch family {
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                Gauge(value: progress) {
                    Image(systemName: "figure.walk")
                } currentValueLabel: {
                    Text(entry.steps.formatted(.number.notation(.compactName)))
                        .font(.system(.caption2, design: .rounded).weight(.bold))
                }
                .gaugeStyle(.accessoryCircular)
                .tint(Color(red: 0.04, green: 0.78, blue: 0.98))
            }
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) {
                    Image(systemName: "figure.walk").foregroundStyle(Color(red: 0.04, green: 0.78, blue: 0.98))
                    Text("TODAY'S STEPS").font(.system(.caption2, weight: .bold)).tracking(1)
                }
                Text(entry.steps.formatted()).font(.system(.title2, design: .rounded).weight(.bold).monospacedDigit())
                ProgressView(value: progress).tint(Color(red: 0.04, green: 0.78, blue: 0.98))
                Text("\(Int(progress * 100))% of \(entry.goal.formatted())")
                    .font(.system(.caption2, design: .rounded)).foregroundStyle(.secondary)
            }
            .padding(.vertical, 2)
            .containerBackground(.fill, for: .widget)
        case .accessoryInline:
            Label("\(entry.steps.formatted()) steps", systemImage: "figure.walk")
        default:
            Text(entry.steps.formatted())
        }
    }
}

struct StegComplication: Widget {
    let kind = "StegComplication"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: StegProvider()) { entry in
            StegComplicationView(entry: entry)
        }
        .configurationDisplayName("Steg")
        .description("Today's step count and progress toward your daily goal.")
        .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

@main
struct StegComplicationBundle: WidgetBundle {
    var body: some Widget {
        StegComplication()
    }
}
