import AppIntents
import SwiftUI
import WidgetKit

struct Flip: AppIntent {
  static var title: LocalizedStringResource = "切换月份"
  @Parameter(title: "月份变化") var direction: Int
  init() {}
  init(_ value: Int) { direction = value }
  func perform() async throws -> some IntentResult {
    let d = UserDefaults.standard
    let value = direction == 0 ? 0 : d.integer(forKey: "offset") + direction
    d.set(min(120, max(-120, value)), forKey: "offset")
    WidgetCenter.shared.reloadTimelines(ofKind: "LeafMonth")
    return .result()
  }
}
struct Options: WidgetConfigurationIntent {
  static var title: LocalizedStringResource = "月历选项"
  @Parameter(title: "周一开始", default: true) var monday: Bool
  @Parameter(title: "显示农历", default: true) var lunar: Bool
  @Parameter(title: "标记放假和调休", default: true) var shifts: Bool
  @Parameter(title: "强调周末", default: true) var weekends: Bool
}
struct Entry: TimelineEntry {
  let date: Date
  let options: Options
  let offset: Int
}
struct Provider: AppIntentTimelineProvider {
  func placeholder(in context: Context) -> Entry {
    Entry(date: .now, options: Options(), offset: 0)
  }
  func snapshot(for configuration: Options, in context: Context) async -> Entry {
    Entry(
      date: .now, options: configuration, offset: UserDefaults.standard.integer(forKey: "offset"))
  }
  func timeline(for configuration: Options, in context: Context) async -> Timeline<Entry> {
    let entry = await snapshot(for: configuration, in: context)
    return Timeline(entries: [entry], policy: .after(entry.date.midnight.add(.day, 1)))
  }
}
struct LeafMonth: View {
  let entry: Entry
  @Environment(\.widgetFamily) var family
  var body: some View {
    let large = family == .systemLarge
    let focus = entry.date.add(.month, entry.offset)
    let first = entry.options.monday ? 2 : 1
    let dates = Almanac.grid(focus, first: first)
    VStack(spacing: large ? 4 : 0) {
      HStack(spacing: 12) {
        Text(focus.format("yyyy年 M月")).font(
          .system(size: large ? 17 : 13, weight: .bold, design: .rounded))
        Spacer()
        Button(intent: Flip(-1)) { Image(systemName: "chevron.left") }
        Button(intent: Flip(0)) { Text("今天").foregroundStyle(.mint) }
        Button(intent: Flip(1)) { Image(systemName: "chevron.right") }
      }.buttonStyle(.plain).font(.caption)
      HStack(spacing: 0) {
        ForEach(0..<7, id: \.self) { i in
          Text(Almanac.weekdays[(first - 1 + i) % 7]).font(.system(size: large ? 11 : 9))
            .foregroundStyle(.secondary).frame(maxWidth: .infinity)
        }
      }
      ForEach(0..<6, id: \.self) { row in
        HStack(spacing: 0) {
          ForEach(0..<7, id: \.self) { col in
            cell(Almanac.describe(dates[row * 7 + col]), large: large, focus: focus)
          }
        }
      }
    }.containerBackground(.background, for: .widget)
  }
  func cell(_ day: DayInfo, large: Bool, focus: Date) -> some View {
    let today = entry.date.midnight == day.date
    let weekend = entry.options.weekends && [1, 7].contains(day.date.weekday)
    let text = day.festival ?? day.term ?? (entry.options.lunar ? day.lunar : "")
    return Link(destination: URL(string: "dayleaf://date/" + day.date.key)!) {
      VStack(spacing: 0) {
        Text(String(day.number)).font(
          .system(size: large ? 15 : 11, weight: .semibold, design: .rounded)
        )
        .foregroundStyle(today ? Color.white : weekend ? .teal : .primary)
        if large && !text.isEmpty {
          Text(text).font(.system(size: 9)).foregroundStyle(
            today ? Color.white : day.term != nil || day.festival != nil ? .orange : .secondary)
        }
      }.frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(today ? Color.teal : Color.clear, in: RoundedRectangle(cornerRadius: 9))
        .overlay(alignment: .topTrailing) {
          if entry.options.shifts && day.shift != nil {
            Text(day.badge).font(.system(size: 8)).foregroundStyle(
              day.badge == "休" ? Color.red : .blue)
          }
        }.opacity(day.date.month == focus.month ? 1 : 0.4)
    }
  }
}
@main struct DayleafWidget: Widget {
  var body: some WidgetConfiguration {
    AppIntentConfiguration(kind: "LeafMonth", intent: Options.self, provider: Provider()) { entry in
      LeafMonth(entry: entry)
    }
    .configurationDisplayName("叶历 · 月历").description("查看农历、节气和调休，点按日期打开叶历。")
    .supportedFamilies([.systemLarge, .systemMedium])
  }
}
