import Foundation

struct DayInfo {
  let date: Date
  let number: Int
  let lunar: String
  let lunarFull: String
  let festival: String?
  let term: String?
  let shift: String?
  var badge: String { String(shift?.prefix(1) ?? "") }
}

enum Almanac {
  static var cal: Calendar {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = .current
    return c
  }
  static let weekdays = Array("日一二三四五六").map(String.init)
  static func date(_ y: Int, _ m: Int, _ d: Int) -> Date? {
    guard (1901...2100).contains(y), (1...12).contains(m), (1...31).contains(d),
      let value = cal.date(from: DateComponents(year: y, month: m, day: d)), value.day == d
    else { return nil }
    return value
  }
  static func grid(_ day: Date, first: Int, fortnight: Bool = false) -> [Date] {
    let anchor = fortnight ? day.midnight : cal.dateInterval(of: .month, for: day)!.start
    let start = anchor.add(.day, -((anchor.weekday - first + 7) % 7))
    return (0..<(fortnight ? 14 : 42)).map { start.add(.day, $0) }
  }
  static func week(_ day: Date, first: Int) -> Int {
    var c = cal
    c.firstWeekday = first
    c.minimumDaysInFirstWeek = 4
    return c.component(.weekOfYear, from: day)
  }
  static func table(_ filename: String) -> [String: String] {
    let root = Bundle.main.resourceURL ?? URL(fileURLWithPath: ".")
    guard let data = try? Data(contentsOf: root.appendingPathComponent(filename + ".json")),
      let result = try? JSONDecoder().decode([String: String].self, from: data)
    else { return [:] }
    return result
  }
  static let holidays = table("holidays")
  static let terms = table("terms")
  static let fixed = [
    101: "元旦", 214: "情人节", 308: "妇女节", 312: "植树节", 401: "愚人节", 501: "劳动节", 504: "青年节", 601: "儿童节",
    701: "建党节", 801: "建军节", 910: "教师节", 1001: "国庆节", 1031: "万圣夜", 1224: "平安夜", 1225: "圣诞节",
  ]
  static let traditional = [
    101: "春节", 115: "元宵节", 202: "龙抬头", 505: "端午节", 707: "七夕", 715: "中元节", 815: "中秋节", 909: "重阳节",
    1208: "腊八节", 1223: "小年",
  ]
  static let months = Array("正二三四五六七八九十冬腊").map(String.init)
  static let numerals = Array("一二三四五六七八九十").map(String.init)
  static let stems = Array("甲乙丙丁戊己庚辛壬癸").map(String.init)
  static let branches = Array("子丑寅卯辰巳午未申酉戌亥").map(String.init)
  static let chinese: Calendar = {
    var c = Calendar(identifier: .chinese)
    c.timeZone = TimeZone(identifier: "Asia/Shanghai")!
    return c
  }()
  private static let lock = NSLock()
  private static var memo = [Date: DayInfo]()
  static func describe(_ input: Date) -> DayInfo {
    lock.lock()
    defer { lock.unlock() }
    let day = input.midnight
    if let hit = memo[day] { return hit }
    var civil = cal.dateComponents([.year, .month, .day], from: day)
    civil.hour = 12
    civil.timeZone = chinese.timeZone
    let noon = cal.date(from: civil)!
    let lunar = chinese.dateComponents([.year, .month, .day, .isLeapMonth], from: noon)
    let y = lunar.year! - 1
    let m = lunar.month!
    let d = lunar.day!
    let leap = lunar.isLeapMonth == true
    let month = (leap ? "闰" : "") + months[m - 1] + "月"
    let num =
      d == 20 ? "二十" : d == 30 ? "三十" : ["初", "十", "廿"][(d - 1) / 10] + numerals[(d - 1) % 10]
    var fest = leap ? nil : traditional[m * 100 + d]
    if m == 12
      && chinese.component(.day, from: chinese.date(byAdding: .day, value: 1, to: noon)!) == 1
    {
      fest = "除夕"
    }
    if day.weekday == 1 {
      if day.month == 5 && (8...14).contains(day.day) { fest = fest ?? "母亲节" }
      if day.month == 6 && (15...21).contains(day.day) { fest = fest ?? "父亲节" }
    }
    let result = DayInfo(
      date: day, number: day.day, lunar: d == 1 ? month : num,
      lunarFull: stems[y % 10] + branches[y % 12] + "年 " + month + num,
      festival: fest ?? fixed[day.month * 100 + day.day], term: terms[day.key],
      shift: holidays[day.key])
    if memo.count > 1500 { memo.removeAll(keepingCapacity: true) }
    memo[day] = result
    return result
  }
  static func reset() {
    lock.lock()
    defer { lock.unlock() }
    memo.removeAll()
  }
}

extension Date {
  var midnight: Date { Almanac.cal.startOfDay(for: self) }
  var year: Int { Almanac.cal.component(.year, from: self) }
  var month: Int { Almanac.cal.component(.month, from: self) }
  var day: Int { Almanac.cal.component(.day, from: self) }
  var weekday: Int { Almanac.cal.component(.weekday, from: self) }
  var weekName: String { "周" + Almanac.weekdays[weekday - 1] }
  var key: String { String(format: "%04d-%02d-%02d", year, month, day) }
  func add(_ unit: Calendar.Component, _ value: Int) -> Date {
    Almanac.cal.date(byAdding: unit, value: value, to: self)!
  }
  func format(_ pattern: String) -> String {
    let f = DateFormatter()
    f.locale = Locale(identifier: "zh_CN")
    f.calendar = Almanac.cal
    f.dateFormat = pattern
    return f.string(from: self)
  }
}
