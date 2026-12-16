import Foundation

enum Source: String, Codable, CaseIterable {
  case local = "本地"
  case event = "系统日历"
  case reminder = "系统提醒事项"
}

struct Record: Identifiable, Codable {
  var id = UUID().uuidString
  var source = Source.local
  var title = ""
  var start: Date
  var end: Date
  var allDay = false
  var task = false
  var done = false
  var notes = ""
  var place = ""
  var url = ""
  var listID = ""
  var alarm = -1
  var repeatIndex = 0
  var locked = false
  var itemID = ""
  var exists = false
  static func blank(_ date: Date, task: Bool = false) -> Self {
    let hour =
      date.midnight == Date().midnight ? min(23, Almanac.cal.component(.hour, from: Date()) + 1) : 9
    let start = Almanac.cal.date(bySettingHour: hour, minute: 0, second: 0, of: date) ?? date
    return Self(start: start, end: start.add(.hour, 1), allDay: task, task: task)
  }
  func overlaps(_ date: Date) -> Bool {
    let base = date.midnight
    if task { return start.midnight == base }
    return start < base.add(.day, 1) && (end > base || start.midnight == base)
  }
  func time(_ use24: Bool) -> String {
    let pattern = use24 ? "HH:mm" : "ah:mm"
    if allDay { return "全天" }
    let suffix = end.midnight != start.midnight ? end.format("M/d ") : ""
    return start.format(pattern) + (task ? "" : " – " + suffix + end.format(pattern))
  }
}

struct LocalFile {
  let path: URL
  func read() throws -> [Record] {
    guard FileManager.default.fileExists(atPath: path.path) else { return [] }
    return try JSONDecoder().decode([Record].self, from: Data(contentsOf: path))
  }
  func write(_ records: [Record]) throws {
    try FileManager.default.createDirectory(
      at: path.deletingLastPathComponent(), withIntermediateDirectories: true)
    try JSONEncoder().encode(records).write(to: path, options: .atomic)
  }
}
