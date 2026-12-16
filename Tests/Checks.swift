import EventKit
import Foundation

@main struct Checks {
  @MainActor static func main() throws {
    let t = Almanac.date(2026, 12, 16)!
    precondition(Almanac.terms.count == 4800 && Almanac.holidays.count > 600)
    precondition(Almanac.describe(t).lunarFull == "丙午年 冬月初八")
    precondition(Almanac.describe(Almanac.date(2026, 2, 17)!).festival == "春节")
    precondition(Almanac.describe(Almanac.date(2026, 2, 16)!).festival == "除夕")
    precondition(Almanac.describe(Almanac.date(2025, 7, 25)!).lunar == "闰六月")
    precondition(Almanac.describe(Almanac.date(2026, 12, 22)!).term == "冬至")
    precondition(Almanac.describe(Almanac.date(2027, 10, 9)!).badge == "班")
    precondition(Almanac.describe(Almanac.date(2027, 1, 1)!).badge == "休")
    precondition(Almanac.describe(Almanac.date(2033, 1, 1)!).badge == "")
    precondition(Almanac.date(2025, 2, 29) == nil && Almanac.date(2024, 2, 29) != nil)
    precondition(Almanac.week(Almanac.date(2021, 1, 1)!, first: 2) == 53)
    precondition(Almanac.week(Almanac.date(2021, 1, 4)!, first: 2) == 1)
    for m in 1...12 {
      for first in 1...7 {
        let anchor = Almanac.date(2026, m, 18)!
        let grid = Almanac.grid(anchor, first: first)
        precondition(grid.first?.weekday == first && grid.count == 42 && Set(grid).count == 42)
        precondition(Almanac.grid(anchor, first: first, fortnight: true).count == 14)
        precondition(grid.contains(anchor))
      }
    }
    let model = Agenda(preview: true)
    let start = t.add(.hour, 23)
    var r = Record(title: "跨天", start: start, end: t.add(.day, 1).add(.hour, 1))
    precondition(r.overlaps(t) && r.overlaps(t.add(.day, 1)))
    r.end = t.add(.day, 1)
    precondition(!r.overlaps(t.add(.day, 1)))
    model.edit(r)
    model.commit()
    precondition(model.local.count == 1 && model.local[0].exists)
    model.edit(model.local[0])
    model.draft.title = "修改"
    model.commit()
    precondition(model.local.count == 1 && model.local[0].title == "修改")
    model.edit(model.local[0])
    model.commit(remove: true)
    precondition(model.local.isEmpty)
    var task = Record.blank(t, task: true)
    task.title = "待办"
    model.edit(task)
    model.commit()
    model.toggle(model.local[0])
    precondition(model.local[0].done && model.entries(on: t, includeDone: false).isEmpty)
    let file = LocalFile(
      path: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
    defer { try? FileManager.default.removeItem(at: file.path) }
    try file.write(model.local)
    let restored = try file.read()
    precondition(restored.count == 1 && restored[0].done)
    try Data("bad".utf8).write(to: file.path)
    do {
      _ = try file.read()
      preconditionFailure("corruption ignored")
    } catch is DecodingError {}
    model.edit(Record.blank(t))
    model.commit()
    precondition(model.alert != nil && model.local.count == 1)
    print(
      "PASS", TimeZone.current.identifier,
      "calendar, shifts, lunar, week numbers, events, tasks, JSON")
  }
}
