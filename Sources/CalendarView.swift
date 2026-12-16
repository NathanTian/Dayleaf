import SwiftUI

struct Glyph: View {
  let name: String
  let help: String
  var active = false
  var action: () -> Void
  @State private var over = false
  init(_ name: String, _ help: String, active: Bool = false, action: @escaping () -> Void) {
    self.name = name
    self.help = help
    self.active = active
    self.action = action
  }
  var body: some View {
    Button(action: action) {
      Image(systemName: name).font(.system(size: 13, weight: .medium)).frame(width: 27, height: 27)
        .foregroundStyle(active ? Color.accentColor : Color.primary.opacity(0.78))
        .background(
          active ? Color.accentColor.opacity(0.14) : Color.primary.opacity(over ? 0.08 : 0),
          in: Circle()
        )
        .contentShape(Circle())
    }.buttonStyle(.plain).onHover { over = $0 }.help(help).accessibilityLabel(help)
  }
}

struct MonthGrid: View {
  @Environment(\.colorScheme) var mode
  @AppStorage("accent") var accent = Palette.jade.rawValue
  @EnvironmentObject var model: Agenda
  @AppStorage("first") var first = 2
  @AppStorage("weeks") var weeks = true
  @AppStorage("lunar") var lunar = true
  @AppStorage("terms") var terms = true
  @AppStorage("festivals") var festivals = true
  @AppStorage("shifts") var shifts = true
  @AppStorage("weekends") var weekends = true
  @AppStorage("scale") var scale = 1.0
  @AppStorage("dots") var dots = 3
  @State private var hovered: Date?
  var fortnight = false
  var compact = false
  var body: some View {
    let days = Almanac.grid(model.selected, first: first, fortnight: fortnight)
    let today = Date().midnight
    VStack(spacing: compact ? 1 : 3) {
      HStack(spacing: 0) {
        if weeks { Text("周").frame(width: 22).foregroundStyle(.tertiary) }
        ForEach(0..<7, id: \.self) { i in
          let n = (i + first - 1) % 7
          Text(Almanac.weekdays[n]).frame(maxWidth: .infinity)
            .foregroundStyle((n == 0 || n == 6) && weekends ? Color.accentColor : .secondary)
        }
      }.font(.system(size: 11, weight: .medium)).frame(height: 22)
      ForEach(0..<(days.count / 7), id: \.self) { row in
        HStack(spacing: 0) {
          if weeks {
            Text("\(Almanac.week(days[row*7],first:first))")
              .font(.system(size: 10, design: .rounded)).foregroundStyle(.tertiary).frame(width: 22)
          }
          ForEach(0..<7, id: \.self) { col in
            let date = days[row * 7 + col]
            cell(Almanac.describe(date), today: today)
          }
        }
      }
    }
  }
  private func cell(_ info: DayInfo, today: Date) -> some View {
    let date = info.date
    let chosen = date == model.selected
    let now = date == today
    let fest = (festivals ? info.festival : nil) ?? (terms ? info.term : nil)
    let label = fest ?? (lunar ? info.lunar : "")
    let off = info.badge == "休"
    let weekendInk =
      mode == .dark
      ? Color(
        nsColor: NSColor(Palette(rawValue: accent)?.color ?? .teal).blended(
          withFraction: 0.32, of: .white) ?? .systemTeal) : Color.accentColor
    let weekend = weekends && (date.weekday == 1 || date.weekday == 7)
    let count = min(dots, model.dotCount(date))
    let h: CGFloat = compact ? 39 : 43
    return Button {
      model.select(date)
    } label: {
      ZStack {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
          .fill(chosen ? Color.accentColor : Color.primary.opacity(hovered == date ? 0.07 : 0))
          .overlay {
            if now && !chosen {
              RoundedRectangle(cornerRadius: 12).stroke(Color.accentColor, lineWidth: 1.4)
            }
          }
          .padding(.horizontal, 1)
        VStack(spacing: 0) {
          Text(String(info.number)).font(
            .system(size: 14.5 * scale, weight: chosen || now ? .bold : .medium, design: .rounded)
          )
          .foregroundStyle(chosen ? Color.white : (weekend || now ? weekendInk : Color.primary))
          if !label.isEmpty {
            Text(label).font(.system(size: 9.5 * scale)).lineLimit(1).minimumScaleFactor(0.7)
              .foregroundStyle(
                chosen ? Color.white.opacity(0.94) : fest != nil ? Color.orange : Color.secondary)
          }
        }.padding(.bottom, 2)
        if shifts && info.shift != nil {
          Text(info.badge).font(.system(size: 8, weight: .semibold))
            .foregroundStyle(chosen ? .white : off ? Color.red : Color.blue)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing).padding(
              .top, 2
            ).padding(.trailing, 3)
        }
        HStack(spacing: 2) {
          ForEach(0..<count, id: \.self) { _ in
            Circle().fill(chosen ? .white : Color.accentColor).frame(width: 3, height: 3)
          }
        }.frame(maxHeight: .infinity, alignment: .bottom).padding(.bottom, 2)
      }.frame(maxWidth: .infinity).frame(height: h).contentShape(Rectangle())
    }.buttonStyle(.plain)
      .opacity(fortnight || date.month == model.selected.month || chosen ? 1 : 0.36)
      .help(
        ([date.key, info.lunarFull, fest, shifts ? info.shift : nil] as [String?]).compactMap { $0 }
          .joined(separator: "  ")
      )
      .onHover { if $0 { hovered = date } else if hovered == date { hovered = nil } }
      .contextMenu {
        Button("新建日程") {
          model.select(date)
          model.showPanel()
          model.edit(.blank(date))
        }
        Button("新建待办") {
          model.select(date)
          model.showPanel()
          model.edit(.blank(date, task: true))
        }
      }
  }
}

struct Navigation: View {
  @EnvironmentObject var model: Agenda
  var desk: Desk?
  var body: some View {
    HStack(spacing: 3) {
      Button {
        model.showPanel()
        model.page = .jump
      } label: {
        HStack(spacing: 4) {
          Text(model.selected.format("yyyy年 M月")).font(
            .system(size: 18, weight: .semibold, design: .rounded))
          Image(systemName: "chevron.down").font(.caption2.bold()).foregroundStyle(.secondary)
        }
      }.buttonStyle(.plain).help("跳转日期  ⌘J")
      Spacer()
      Glyph("chevron.left", "向前翻页") { move(-1) }
      Button("今天") { model.select(Date()) }.buttonStyle(.plain).font(
        .system(size: 12, weight: .medium)
      )
      .foregroundStyle(Color.accentColor).padding(.horizontal, 8).frame(height: 24)
      .background(Color.accentColor.opacity(0.12), in: Capsule()).help("空格键回到今天")
      Glyph("chevron.right", "向后翻页") { move(1) }
      if let desk {
        Glyph("xmark", "关闭组件") { model.toggleDesk(desk) }
      } else {
        Glyph(model.pinned ? "pin.fill" : "pin", "固定窗口", active: model.pinned) {
          model.pinned.toggle()
        }
      }
    }
  }
  func move(_ dir: Int) {
    if desk == .two || desk == .list {
      model.select(model.selected.add(.day, 14 * dir))
    } else {
      model.select(model.selected.add(.month, dir))
    }
  }
}

struct AgendaList: View {
  @EnvironmentObject var model: Agenda
  @AppStorage("range") var range = 7
  @AppStorage("use24") var use24 = true
  @AppStorage("showDone") var showDone = true
  @AppStorage("weeks") var weeks = true
  @AppStorage("lunar") var lunar = true
  @AppStorage("first") var first = 2
  @AppStorage("shifts") var shifts = true
  @AppStorage("terms") var terms = true
  @AppStorage("festivals") var festivals = true
  var desk: Desk?
  var body: some View {
    let days = (0..<(desk == nil ? range : 14)).map { model.selected.add(.day, $0) }
    let grouped = days.map { model.entries(on: $0, includeDone: showDone) }
    VStack(spacing: 8) {
      heading(model.selected)
      ScrollView {
        VStack(alignment: .leading, spacing: 7) {
          if grouped.allSatisfy({ $0.isEmpty }) {
            Button {
              add(false)
            } label: {
              HStack(spacing: 12) {
                Image(systemName: "calendar.badge.plus").font(.system(size: 23)).foregroundStyle(
                  Color.accentColor)
                VStack(alignment: .leading, spacing: 3) {
                  Text(days.count == 1 ? "当天暂无安排" : "所选日期起 \(days.count) 天内暂无安排").font(
                    .callout.weight(.medium))
                  Text("点击添加日程").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
              }.padding(13).background(
                Color.accentColor.opacity(0.065), in: RoundedRectangle(cornerRadius: 13))
            }.buttonStyle(.plain)
          } else {
            ForEach(days.indices, id: \.self) { i in
              if !grouped[i].isEmpty {
                if i > 0 {
                  Text(days[i].format("M月d日 EEE")).font(.caption.bold()).foregroundStyle(.secondary)
                    .padding(.top, 4)
                }
                ForEach(grouped[i]) { rec in row(rec) }
              } else if i == 0 {
                Text("当天暂无安排").foregroundStyle(.secondary).font(.callout)
              }
            }
          }
        }.frame(maxWidth: .infinity, alignment: .leading)
      }.id(model.selected)
    }
  }
  func add(_ task: Bool) {
    model.showPanel()
    model.edit(.blank(model.selected, task: task))
  }
  func heading(_ day: Date) -> some View {
    let info = Almanac.describe(day)
    let subtitle: [String?] = [
      lunar ? info.lunarFull : nil, festivals ? info.festival : nil, terms ? info.term : nil,
      shifts ? info.shift.map { String($0.dropFirst()) + (info.badge == "休" ? "假期" : "补班") } : nil,
    ]
    return HStack(spacing: 4) {
      VStack(alignment: .leading, spacing: 4) {
        HStack(spacing: 5) {
          if day == Date().midnight { Text("今天").foregroundStyle(Color.accentColor) }
          Text(day.format("M月d日 EEE"))
          if weeks {
            Text("· 第\(Almanac.week(day,first:first))周").foregroundStyle(.secondary).font(.caption)
          }
        }.font(.system(size: 14, weight: .semibold))
        let detail = subtitle.compactMap { $0 }.joined(separator: " · ")
        if !detail.isEmpty {
          Text(detail).font(.caption).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(
            0.75)
        }
      }
      Spacer()
      Glyph("checklist", "添加待办  ⌘T") { add(true) }
      Glyph("plus", "添加日程  ⌘N", active: true) { add(false) }
    }
  }
  func row(_ rec: Record) -> some View {
    let accent: Color = rec.task ? .orange : .accentColor
    return HStack(spacing: 8) {
      if rec.task {
        Button {
          model.toggle(rec)
        } label: {
          Image(systemName: rec.done ? "checkmark.circle.fill" : "circle").font(.title3)
            .foregroundStyle(accent)
        }
        .buttonStyle(.plain).disabled(rec.locked)
      } else {
        Capsule().fill(accent).frame(width: 3, height: 23)
      }
      Button {
        model.showPanel()
        model.edit(rec)
      } label: {
        HStack {
          Text(rec.title.isEmpty ? "无标题" : rec.title).font(.callout.weight(.medium)).strikethrough(
            rec.done
          ).lineLimit(1)
          Spacer()
          Text(rec.time(use24)).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
        }.contentShape(Rectangle())
      }.buttonStyle(.plain)
    }.padding(.horizontal, 9).padding(.vertical, 5).background(
      accent.opacity(0.085), in: RoundedRectangle(cornerRadius: 8)
    ).opacity(rec.done ? 0.55 : 1)
  }
}

struct MainView: View {
  @EnvironmentObject var model: Agenda
  @AppStorage("use24") var use24 = true
  @AppStorage("seconds") var seconds = false
  var body: some View {
    VStack(spacing: 8) {
      Navigation()
      MonthGrid()
      Divider().padding(.vertical, 3)
      AgendaList()
      Divider()
      HStack(spacing: 5) {
        Glyph("gearshape", "设置  ⌘,") { model.page = .settings }
        Menu {
          ForEach(Desk.allCases) { desk in
            Button {
              model.toggleDesk(desk)
            } label: {
              Label(
                desk.rawValue, systemImage: model.visible.contains(desk) ? "checkmark" : desk.symbol
              )
            }
          }
        } label: {
          Image(systemName: "square.grid.2x2").frame(width: 24, height: 24)
        }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().help("桌面小组件")
        Spacer()
        TimelineView(
          .periodic(
            from: Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970 / 60) * 60),
            by: seconds ? 1 : 60)
        ) { ctx in
          Text(ctx.date.format((use24 ? "HH:mm" : "ah:mm") + (seconds ? ":ss" : "")))
            .font(.system(size: 12, weight: .medium, design: .rounded)).monospacedDigit()
            .foregroundStyle(.secondary)
        }
        Glyph("power", "退出叶历  ⌘Q") { NSApp.terminate(nil) }
      }
    }
  }
}
