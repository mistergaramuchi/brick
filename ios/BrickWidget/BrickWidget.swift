import SwiftUI
import WidgetKit

private let appGroupId = "group.com.almondapps.brick.widgets"

struct BrickEntry: TimelineEntry {
    let date: Date
    let widgetType: String
    let habitId: String
    let title: String
    let iconKey: String
    let streak: Int
    let completedToday: Bool
    let weekProgress: String
    let tapToComplete: Bool
    let empty: Bool
    let listItems: [BrickListItem]
}

struct BrickListItem: Identifiable {
    let id: String
    let title: String
    let iconKey: String
    let colorKey: String
    let completed: Bool
}

struct BrickProvider: TimelineProvider {
    func placeholder(in context: Context) -> BrickEntry {
        BrickEntry(
            date: Date(),
            widgetType: "singleBrick",
            habitId: "",
            title: "Brick",
            iconKey: "brick",
            streak: 0,
            completedToday: false,
            weekProgress: "0000000",
            tapToComplete: false,
            empty: true,
            listItems: []
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (BrickEntry) -> Void) {
        completion(entry(for: context.family))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<BrickEntry>) -> Void) {
        completion(Timeline(entries: [entry(for: context.family)], policy: .after(Date().addingTimeInterval(900))))
    }

    private func entry(for family: WidgetFamily) -> BrickEntry {
        let defaults = UserDefaults(suiteName: appGroupId)
        let prefix = keyPrefix(for: family)
        return BrickEntry(
            date: Date(),
            widgetType: defaults?.string(forKey: "\(prefix)_widget_type") ?? "singleBrick",
            habitId: defaults?.string(forKey: "\(prefix)_habit_id") ?? "",
            title: defaults?.string(forKey: "\(prefix)_title") ?? "Brick",
            iconKey: defaults?.string(forKey: "\(prefix)_icon_key") ?? "brick",
            streak: defaults?.integer(forKey: "\(prefix)_streak") ?? 0,
            completedToday: defaults?.bool(forKey: "\(prefix)_completed_today") ?? false,
            weekProgress: defaults?.string(forKey: "\(prefix)_week_progress") ?? "0000000",
            tapToComplete: defaults?.bool(forKey: "\(prefix)_tap_to_complete") ?? false,
            empty: defaults?.bool(forKey: "\(prefix)_empty") ?? true,
            listItems: listItems(defaults: defaults, prefix: prefix)
        )
    }

    private func listItems(defaults: UserDefaults?, prefix: String) -> [BrickListItem] {
        let ids = splitList(defaults?.string(forKey: "\(prefix)_list_ids") ?? "")
        let titles = splitList(defaults?.string(forKey: "\(prefix)_list_titles") ?? "")
        let icons = splitList(defaults?.string(forKey: "\(prefix)_list_icon_keys") ?? "")
        let colors = splitList(defaults?.string(forKey: "\(prefix)_list_color_keys") ?? "")
        let completed = splitList(defaults?.string(forKey: "\(prefix)_list_completed") ?? "")
        return ids.enumerated().map { index, id in
            BrickListItem(
                id: id,
                title: titles.indices.contains(index) ? titles[index] : "Brick",
                iconKey: icons.indices.contains(index) ? icons[index] : "brick",
                colorKey: colors.indices.contains(index) ? colors[index] : "sage",
                completed: completed.indices.contains(index) ? completed[index] == "1" : false
            )
        }
    }

    private func splitList(_ raw: String) -> [String] {
        raw.split(separator: "|").map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
    }

    private func keyPrefix(for family: WidgetFamily) -> String {
        if family == .systemSmall {
            return "brick_small"
        }
        if family == .systemLarge {
            return "brick_large"
        }
        return "brick_medium"
    }
}

struct BrickWidgetView: View {
    @Environment(\.widgetFamily) private var family

    var entry: BrickEntry

    var body: some View {
        Group {
            if entry.widgetType == "brickList" || family == .systemLarge {
                listLayout
            } else if family == .systemSmall {
                smallLayout
            } else {
                mediumLayout
            }
        }
        .padding()
        .widgetURL(widgetURL)
    }

    private var listLayout: some View {
        VStack(alignment: .leading, spacing: family == .systemLarge ? 12 : 10) {
            HStack {
                Text("Today")
                    .font(family == .systemLarge ? .title2.weight(.bold) : .title3.weight(.semibold))
                Spacer()
                openButton
            }

            if family == .systemLarge {
                Text("Place bricks due today")
                    .font(.subheadline)
                    .foregroundColor(Color.gray)
                Divider()
            }

            if entry.listItems.isEmpty {
                Text("No bricks due today")
                    .font(.subheadline)
                    .foregroundColor(Color.gray)
                    .lineLimit(2)
            } else {
                ForEach(Array(entry.listItems.prefix(listLimit))) { item in
                    listRow(item)
                }
            }
            Spacer(minLength: 0)
        }
    }

    private var listLimit: Int {
        if family == .systemLarge { return 4 }
        return 3
    }

    @ViewBuilder
    private func listRow(_ item: BrickListItem) -> some View {
        let accent = brickColor(for: item.colorKey)
        let row = HStack(spacing: family == .systemLarge ? 10 : 8) {
            Image(systemName: item.completed ? "checkmark.circle.fill" : "circle")
                .font(.system(size: family == .systemLarge ? 22 : 17, weight: .semibold))
                .foregroundColor(accent)
            Image(systemName: symbolName(for: item.iconKey))
                .font(.system(size: family == .systemLarge ? 18 : 15, weight: .semibold))
                .foregroundColor(accent)
            Text(item.title)
                .font(family == .systemLarge ? .headline : .subheadline)
                .fontWeight(family == .systemLarge ? .semibold : .regular)
                .lineLimit(1)
            Spacer(minLength: 0)
        }
        .frame(minHeight: family == .systemLarge ? 42 : 28)

        if item.completed {
            row
        } else {
            Link(destination: URL(string: "brick://complete?habitId=\(item.id)&homeWidget=true")!) {
                row
            }
        }
    }

    private var smallLayout: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                iconTile
                Spacer()
            }
            Text(entry.title)
                .font(.headline)
                .lineLimit(2)
            Spacer()
            HStack(alignment: .lastTextBaseline, spacing: 4) {
                Text("\(entry.streak)")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                Text("days")
                    .font(.caption)
                    .foregroundColor(Color.gray)
            }
        }
    }

    private var mediumLayout: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                iconTile
                Text(entry.title)
                    .font(.title3.weight(.semibold))
                    .lineLimit(1)
                Spacer()
                openButton
            }

            statusText
                .font(.subheadline)
                .foregroundColor(Color.gray)
                .lineLimit(1)

            weekStrip

            Spacer()

            HStack(alignment: .lastTextBaseline, spacing: 4) {
                Text("\(entry.streak)")
                    .font(.system(size: 38, weight: .bold, design: .rounded))
                Text("day streak")
                    .font(.subheadline)
                    .foregroundColor(Color.gray)
            }
        }
    }

    private var largeLayout: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(entry.title)
                        .font(.headline)
                        .lineLimit(1)
                    statusText
                        .font(.caption)
                        .foregroundColor(Color.gray)
                }
                Spacer()
                iconTile
                openButton
            }

            Divider()
            widgetRow(label: "Today", value: entry.completedToday ? "Done" : "Open")
            widgetRow(label: "Current streak", value: "\(entry.streak) days")
            Spacer()
            weekStrip
        }
    }

    private var iconTile: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(red: 0.43, green: 0.63, blue: 0.43))
            Image(systemName: entry.completedToday ? "checkmark" : symbolName)
                .font(.system(size: 21, weight: .semibold))
                .foregroundColor(.white)
        }
        .frame(width: 46, height: 46)
    }

    private var openButton: some View {
        Link(destination: URL(string: "brick://open?homeWidget=true")!) {
            Image(systemName: "square.stack.3d.up.fill")
                .font(.system(size: 21, weight: .semibold))
                .foregroundColor(Color(red: 0.43, green: 0.63, blue: 0.43))
                .frame(width: 34, height: 34)
        }
    }

    private var statusText: Text {
        Text(entry.empty ? "Create your first brick" : entry.completedToday ? "Done today" : "Open today")
    }

    private var weekStrip: some View {
        VStack(spacing: 5) {
            HStack {
                ForEach(["M", "T", "W", "T", "F", "S", "S"], id: \.self) { day in
                    Text(day)
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(Color(red: 0.12, green: 0.14, blue: 0.16))
                        .frame(maxWidth: .infinity)
                }
            }
            HStack {
                ForEach(Array(entry.weekProgress.prefix(7).enumerated()), id: \.offset) { _, value in
                    Circle()
                        .fill(value == "1" ? Color(red: 0.43, green: 0.63, blue: 0.43) : Color.gray.opacity(0.25))
                        .frame(width: 8, height: 8)
                        .frame(maxWidth: .infinity)
                }
            }
        }
    }

    private func widgetRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.caption)
                .foregroundColor(Color.gray)
            Spacer()
            Text(value)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(Color(red: 0.43, green: 0.63, blue: 0.43))
        }
    }

    private var widgetURL: URL? {
        if entry.widgetType == "brickList" || family == .systemLarge {
            return nil
        }
        if entry.tapToComplete && !entry.habitId.isEmpty {
            return URL(string: "brick://complete?habitId=\(entry.habitId)&homeWidget=true")
        }
        return nil
    }

    private var symbolName: String {
        symbolName(for: entry.iconKey)
    }

    private func symbolName(for iconKey: String) -> String {
        switch iconKey {
        case "run":
            return "figure.run"
        case "walk":
            return "figure.walk"
        case "book":
            return "book"
        case "study":
            return "graduationcap"
        case "write":
            return "pencil"
        case "lift":
            return "dumbbell"
        case "bike":
            return "bicycle"
        case "swim":
            return "figure.pool.swim"
        case "yoga":
            return "figure.mind.and.body"
        case "water":
            return "drop"
        case "sleep":
            return "moon"
        case "food":
            return "fork.knife"
        case "leaf":
            return "leaf"
        case "music":
            return "music.note"
        case "instrument":
            return "pianokeys"
        case "art":
            return "paintpalette"
        case "camera":
            return "camera"
        case "code":
            return "chevron.left.forwardslash.chevron.right"
        case "work":
            return "briefcase"
        case "money":
            return "dollarsign.circle"
        case "home":
            return "house"
        case "clean":
            return "sparkles"
        case "calendar":
            return "calendar"
        case "phone":
            return "phone"
        case "people":
            return "person.2"
        case "heart":
            return "heart"
        case "medical":
            return "pills"
        case "brush":
            return "paintbrush"
        case "tooth":
            return "face.smiling"
        case "pray":
            return "hands.sparkles"
        case "language":
            return "translate"
        case "garden":
            return "leaf"
        case "pet":
            return "pawprint"
        case "travel":
            return "airplane.departure"
        case "mountain":
            return "mountain.2"
        case "compass":
            return "location.north"
        case "star":
            return "star"
        case "bolt":
            return "bolt"
        case "spark":
            return "sparkles"
        case "brick":
            return "square.stack.3d.up"
        default:
            return "square.stack.3d.up"
        }
    }

    private func brickColor(for colorKey: String) -> Color {
        switch colorKey {
        case "blue":
            return Color(red: 0.50, green: 0.65, blue: 0.79)
        case "sand":
            return Color(red: 0.94, green: 0.86, blue: 0.77)
        case "lilac":
            return Color(red: 0.80, green: 0.72, blue: 0.85)
        case "clay":
            return Color(red: 0.82, green: 0.60, blue: 0.52)
        case "slate":
            return Color(red: 0.53, green: 0.58, blue: 0.60)
        default:
            return Color(red: 0.43, green: 0.55, blue: 0.38)
        }
    }
}

@main
struct BrickWidget: Widget {
    let kind = "BrickWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: BrickProvider()) { entry in
            BrickWidgetView(entry: entry)
        }
        .configurationDisplayName("Brick")
        .description("Track one Brick habit from your home screen.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}
