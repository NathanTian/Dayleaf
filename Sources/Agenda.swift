import EventKit
import ServiceManagement
import SwiftUI

enum Page { case calendar, settings, edit, jump }
enum Desk: String, CaseIterable, Identifiable {
  case month = "整月日历"
  case two = "双周与日程"
  case list = "近期安排"
  var id: String { rawValue }
  var symbol: String {
    switch self {
    case .month: return "calendar"
    case .two: return "rectangle.split.1x2"
    case .list: return "list.bullet"
    }
  }
}

enum Palette: String, CaseIterable {
  case jade = "青竹"
  case blue = "海蓝"
  case pink = "蔷薇"
  case orange = "橘子"
  case violet = "紫藤"
  case red = "朱砂"
  var color: Color {
    switch self {
    case .jade: return Color(red: 0.02, green: 0.55, blue: 0.45)
    case .blue: return .blue
    case .pink: return .pink
    case .orange: return .orange
    case .violet: return .purple
    case .red: return .red
    }
  }
}
struct Message: Identifiable {
  let id = UUID()
  let text: String
}
struct AgendaError: LocalizedError {
  var errorDescription: String?
  init(_ s: String) { errorDescription = s }
}

@MainActor final class Agenda: ObservableObject {
  @Published var selected = Date().midnight
  @Published var page = Page.calendar
  @Published var pinned = false
  @Published var draft = Record.blank(Date())
  @Published var local: [Record] = [] { didSet { counts.removeAll() } }
  @Published var system: [Record] = [] { didSet { counts.removeAll() } }
  @Published var alert: Message?
  @Published var visible = Set<Desk>()
  @Published var connectedEvents = UserDefaults.standard.bool(forKey: "connectedEvents")
  @Published var connectedTasks = UserDefaults.standard.bool(forKey: "connectedTasks")
  @Published var launch = SMAppService.mainApp.status == .enabled
  let store = EKEventStore()
  private var references = [String: EKCalendarItem]()
  private let file = LocalFile(
    path: URL.applicationSupportDirectory.appending(path: "Dayleaf/agenda.json"))
  private var damaged = false
  private var generation = 0
  var showPanel: () -> Void = {}

  var toggleDesk: (Desk) -> Void = { _ in }
  var updateShortcut: () -> Void = {}
  var isPreview = false

  init(preview: Bool = false) {
    isPreview = preview
    if preview {
      connectedEvents = false
      connectedTasks = false
      return
    }
    do { local = try file.read() } catch {
      damaged = true
      fail("本地文件读取失败，已暂停写入。" + error.localizedDescription)
    }
    refresh()
  }
  func fail(_ text: String) { alert = Message(text: text) }
  private var counts = [Date: Int]()
  func dotCount(_ day: Date) -> Int {
    if let count = counts[day] { return count }
    if counts.count > 500 { counts.removeAll(keepingCapacity: true) }
    let count = entries(on: day, includeDone: false).count
    counts[day] = count
    return count
  }
  func entries(on date: Date, includeDone: Bool = true) -> [Record] {
    (local + system).filter { (includeDone || !$0.done) && $0.overlaps(date) }.sorted {
      if $0.done != $1.done { return !$0.done }
      if $0.allDay != $1.allDay { return $0.allDay }
      return $0.start < $1.start
    }
  }
  func select(_ day: Date) {
    guard (1901...2100).contains(day.year) else { return }
    let change = selected.month != day.month || selected.year != day.year
    selected = day.midnight
    if change { refresh() }
  }
  func edit(_ record: Record) {
    draft = record
    page = .edit
  }
  func authorized(_ type: EKEntityType) -> Bool {
    EKEventStore.authorizationStatus(for: type) == .fullAccess
  }
  func connect(_ type: EKEntityType, _ enabled: Bool) async {
    do {
      if enabled && !authorized(type) {
        let granted =
          try await
          (type == .event
          ? store.requestFullAccessToEvents() : store.requestFullAccessToReminders())
        guard granted else { throw AgendaError("请先在「系统设置 → 隐私与安全性」中允许叶历完全访问对应项目。") }
        store.reset()
      }
      if type == .event {
        connectedEvents = enabled
        UserDefaults.standard.set(enabled, forKey: "connectedEvents")
      } else {
        connectedTasks = enabled
        UserDefaults.standard.set(enabled, forKey: "connectedTasks")
      }
      refresh()
    } catch { fail(error.localizedDescription) }
  }
  func calendars(_ source: Source) -> [EKCalendar] {
    store.calendars(for: source == .event ? .event : .reminder).filter {
      $0.allowsContentModifications
    }
  }
  func preferred(_ source: Source) -> EKCalendar? {
    source == .event ? store.defaultCalendarForNewEvents : store.defaultCalendarForNewReminders()
  }
  func refresh() {
    guard !isPreview else { return }
    generation += 1
    let token = generation
    let start = selected.add(.day, -44)
    let end = selected.add(.day, 65)
    var results = [Record]()
    var refs = [String: EKCalendarItem]()
    if connectedEvents && !authorized(.event) {
      connectedEvents = false
      UserDefaults.standard.set(false, forKey: "connectedEvents")
    }
    if connectedTasks && !authorized(.reminder) {
      connectedTasks = false
      UserDefaults.standard.set(false, forKey: "connectedTasks")
    }
    if connectedEvents && authorized(.event) {
      let predicate = store.predicateForEvents(withStart: start, end: end, calendars: nil)
      for event in store.events(matching: predicate) {
        guard let date = event.startDate, let stop = event.endDate else { continue }
        let record = convert(event, start: date, end: stop, all: event.isAllDay)
        results.append(record)
        refs[record.id] = event
      }
    }
    if connectedTasks && authorized(.reminder) {
      let reminders = store.predicateForReminders(in: nil)
      store.fetchReminders(matching: reminders) { [weak self] items in
        DispatchQueue.main.async {
          guard let self, self.generation == token else { return }
          var final = results
          var mapping = refs
          for item in items ?? [] {
            guard let due = item.dueDateComponents, let date = Almanac.cal.date(from: due),
              date >= start, date < end
            else { continue }
            let record = self.convert(
              item, start: date, end: date.add(.hour, 1), all: due.hour == nil)
            final.append(record)
            mapping[record.id] = item
          }
          self.system = final
          self.references = mapping
        }
      }
    } else {
      system = results
      references = refs
    }
  }
  private func convert(_ item: EKCalendarItem, start: Date, end: Date, all: Bool) -> Record {
    let reminder = item as? EKReminder
    let id = item.calendarItemIdentifier + "-" + String(start.timeIntervalSince1970)
    let locked =
      !item.calendar.allowsContentModifications || (item as? EKEvent)?.hasAttendees == true
    return Record(
      id: id, source: reminder == nil ? .event : .reminder, title: item.title ?? "", start: start,
      end: end,
      allDay: all, task: reminder != nil, done: reminder?.isCompleted ?? false,
      notes: item.notes ?? "",
      place: item.location ?? "", url: item.url?.absoluteString ?? "",
      listID: item.calendar.calendarIdentifier,
      alarm: -2, repeatIndex: item.hasRecurrenceRules ? -1 : 0, locked: locked,
      itemID: item.calendarItemIdentifier, exists: true)
  }
  func toggle(_ rec: Record) {
    var copy = rec
    copy.done.toggle()
    do {
      if rec.source == .local {
        try persist(copy)
      } else {
        guard let item = references[rec.id] as? EKReminder, !rec.locked else {
          throw AgendaError("无法更改这项提醒。")
        }
        item.isCompleted = copy.done
        try store.save(item, commit: true)
        refresh()
      }
    } catch {
      references[rec.id]?.rollback()
      fail(error.localizedDescription)
    }
  }
  private func persist(_ record: Record, remove: Bool = false) throws {
    guard !damaged else { throw AgendaError("为保护原始数据，请先修复 agenda.json。") }
    var copy = local.filter { $0.id != record.id }
    if !remove {
      var saved = record
      saved.exists = true
      copy.append(saved)
    }
    if !isPreview { try file.write(copy) }
    local = copy
  }
  func commit(remove: Bool = false) {
    var r = draft
    r.title = r.title.trimmingCharacters(in: .whitespacesAndNewlines)
    do {
      guard !r.locked else { throw AgendaError("这是只读项目。") }
      if !remove {
        guard (1901...2100).contains(r.start.year) else {
          throw AgendaError("日期须在 1901 至 2100 年内。")
        }
        guard !r.title.isEmpty else { throw AgendaError("请输入标题。") }
        if r.allDay {
          r.start = r.start.midnight
          r.end = max(r.start.add(.day, 1), r.end.midnight)
        }
        if !r.task && r.end <= r.start { throw AgendaError("结束时间应晚于开始时间。") }
        if !r.url.isEmpty && URL(string: r.url)?.scheme == nil { throw AgendaError("请输入含协议的完整网址。") }
      }
      if r.source == .local {
        try persist(r, remove: remove)
      } else {
        let item: EKCalendarItem
        if r.exists {
          guard let current = references[r.id] else { throw AgendaError("此项目已变动，请返回日历并重新打开。") }
          item = current
        } else {
          item = r.task ? EKReminder(eventStore: store) : EKEvent(eventStore: store)
        }
        if remove {
          if let event = item as? EKEvent {
            try store.remove(event, span: .thisEvent, commit: true)
          }
          if let task = item as? EKReminder { try store.remove(task, commit: true) }
        } else {
          guard
            let list =
              (r.listID.isEmpty ? preferred(r.source) : store.calendar(withIdentifier: r.listID)),
            list.allowsContentModifications
          else { throw AgendaError("请先选择可写入的日历或列表。") }
          item.calendar = list
          item.title = r.title
          item.notes = r.notes
          item.location = r.place
          item.url = r.url.isEmpty ? nil : URL(string: r.url)
          if r.alarm != -2 {
            item.alarms = r.alarm < 0 ? nil : [EKAlarm(relativeOffset: Double(-60 * r.alarm))]
          }
          if r.repeatIndex > 0 {
            let frequency: [EKRecurrenceFrequency] = [.daily, .weekly, .weekly, .monthly, .yearly]
            item.recurrenceRules = [
              EKRecurrenceRule(
                recurrenceWith: frequency[r.repeatIndex - 1], interval: r.repeatIndex == 3 ? 2 : 1,
                end: nil)
            ]
          }
          if let event = item as? EKEvent {
            event.isAllDay = r.allDay
            event.startDate = r.start
            event.endDate = r.end
            try store.save(event, span: .thisEvent, commit: true)
          } else if let task = item as? EKReminder {
            var parts = Almanac.cal.dateComponents(
              r.allDay ? [.year, .month, .day] : [.year, .month, .day, .hour, .minute],
              from: r.start)
            parts.calendar = Almanac.cal
            if !r.allDay { parts.timeZone = .current }
            task.dueDateComponents = parts
            if let start = task.startDateComponents?.date, start > r.start {
              task.startDateComponents = parts
            }
            try store.save(task, commit: true)
          }
        }
      }
      if !remove { select(r.start) }
      page = .calendar
      refresh()
    } catch {
      references[r.id]?.rollback()
      fail(error.localizedDescription)
    }
  }
}
