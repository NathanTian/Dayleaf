import EventKit
import ServiceManagement
import SwiftUI

struct Heading: View {
  @EnvironmentObject var model: Agenda
  let title: String
  init(_ title: String) { self.title = title }
  var body: some View {
    HStack {
      Glyph("chevron.left", "返回月历") { model.page = .calendar }
      Text(title).font(.title3.bold())
      Spacer()
    }
  }
}

struct JumpView: View {
  @EnvironmentObject var model: Agenda
  @State var target: Date
  var body: some View {
    VStack(spacing: 14) {
      Heading("跳转日期")
      Divider()
      Spacer()
      Text(target.format("yyyy年 M月 d日")).font(.title.bold())
      Text(Almanac.describe(target).lunarFull).foregroundStyle(.secondary)
      DatePicker(
        "选择日期", selection: $target, in: Almanac.date(1901, 1, 1)!...Almanac.date(2100, 12, 31)!,
        displayedComponents: .date
      )
      .datePickerStyle(.graphical).labelsHidden().fixedSize()
      HStack {
        Button("今天") { target = Date().midnight }
        Button("跳到所选日期") {
          model.select(target)
          model.page = .calendar
        }.keyboardShortcut(.defaultAction)
      }
      Spacer()
    }
  }
}

struct Editor: View {
  @EnvironmentObject var model: Agenda
  @Binding var r: Record
  @State var confirm = false
  @FocusState var typing: Bool
  var body: some View {
    VStack(spacing: 9) {
      Heading((r.locked ? "查看" : r.exists ? "编辑" : "新建") + (r.task ? "待办" : "日程"))
      Divider()
      ScrollView {
        VStack(alignment: .leading, spacing: 13) {
          TextField("标题", text: $r.title).font(.title3.weight(.medium)).textFieldStyle(.plain)
            .focused($typing)
            .padding(10).background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 9))
          if !r.exists {
            Picker("类型", selection: $r.task) {
              Text("日程").tag(false)
              Text("待办").tag(true)
            }.pickerStyle(.segmented).onChange(of: r.task) { _, task in
              r.source = .local
              r.allDay = task
              r.listID = ""
            }
            Picker("保存到", selection: $r.source) {
              Text("仅在本机").tag(Source.local)
              if r.task && model.connectedTasks { Text("系统提醒事项").tag(Source.reminder) }
              if !r.task && model.connectedEvents { Text("系统日历").tag(Source.event) }
            }
          } else {
            LabeledContent("来源", value: r.source.rawValue)
          }
          if r.source != .local {
            Picker("列表", selection: $r.listID) {
              Text("系统默认").tag("")
              ForEach(model.calendars(r.source), id: \.calendarIdentifier) { c in
                Text(c.title).tag(c.calendarIdentifier)
              }
              if r.locked { Text("只读").tag(r.listID) }
            }
          }
          Divider()
          Toggle(r.task ? "仅日期" : "全天", isOn: $r.allDay).toggleStyle(.switch)
            .onChange(of: r.allDay) { _, all in
              if all {
                r.end = r.start.midnight.add(.day, 1)
              } else {
                r.end = r.start.add(.hour, 1)
              }
            }
          DatePicker(
            r.task ? "截止" : "开始", selection: $r.start,
            displayedComponents: r.allDay ? [.date] : [.date, .hourAndMinute]
          )
          .onChange(of: r.start) { old, new in
            if r.allDay {
              r.end = new.midnight.add(
                .day,
                max(
                  1,
                  Almanac.cal.dateComponents([.day], from: old.midnight, to: r.end.midnight).day
                    ?? 1))
            } else {
              r.end = new.addingTimeInterval(max(60, r.end.timeIntervalSince(old)))
            }
          }
          if !r.task {
            DatePicker(
              r.allDay ? "结束（不含）" : "结束", selection: $r.end,
              displayedComponents: r.allDay ? [.date] : [.date, .hourAndMinute])
          }
          if r.source != .local {
            Picker("提醒", selection: $r.alarm) {
              if r.exists { Text("保留原设置").tag(-2) }
              Text("无").tag(-1)
              Text("准时").tag(0)
              ForEach([5, 10, 15, 30, 60, 1440], id: \.self) { m in Text("提前 \(m) 分钟").tag(m) }
            }
            if !r.exists {
              Picker("重复", selection: $r.repeatIndex) {
                ForEach(Array(["永不", "每天", "每周", "每两周", "每月", "每年"].enumerated()), id: \.offset) {
                  i, name in Text(name).tag(i)
                }
              }
            } else if r.repeatIndex == -1 {
              Text(r.task ? "这是重复提醒，删除会移除整条提醒。" : "修改和删除仅影响本次日程。").font(.caption).foregroundStyle(
                .secondary)
            }
          }
          Divider()
          TextField("地点", text: $r.place)
          TextField("网址", text: $r.url)
          TextField("备注", text: $r.notes, axis: .vertical).lineLimit(2...5)
          if r.source == .local {
            Text("本地项目仅保存在此 Mac。若需要系统通知，请在设置中连接日历或提醒事项，并在新建时选择对应来源。").font(.caption)
              .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
          }
        }.textFieldStyle(.roundedBorder).padding(3).disabled(r.locked)
      }
      Divider()
      HStack {
        if r.exists && !r.locked {
          Button("删除", role: .destructive) { confirm = true }.foregroundStyle(.red)
        }
        Spacer()
        Button("返回") { model.page = .calendar }
        if !r.locked {
          Button("保存") { model.commit() }.keyboardShortcut(.defaultAction).disabled(
            r.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
      }
    }.onAppear { typing = !r.locked }
      .alert("删除「\(r.title)」？", isPresented: $confirm) {
        Button("取消", role: .cancel) {}
        Button("删除", role: .destructive) { model.commit(remove: true) }
      } message: {
        Text(
          r.source == .local
            ? "删除后无法撤销。" : (r.repeatIndex == -1 && !r.task ? "仅删除系统日历中这一次日程。" : "将从对应系统账户删除此项目。"))
      }
  }
}

struct SettingsView: View {
  @EnvironmentObject var model: Agenda
  @AppStorage("first") var first = 2
  @AppStorage("lunar") var lunar = true
  @AppStorage("festivals") var festivals = true
  @AppStorage("terms") var terms = true
  @AppStorage("shifts") var shifts = true
  @AppStorage("weekends") var weekends = true
  @AppStorage("weeks") var weeks = true
  @AppStorage("use24") var use24 = true
  @AppStorage("seconds") var seconds = false
  @AppStorage("remember") var remember = false
  @AppStorage("bar") var bar = 1
  @AppStorage("pattern") var pattern = "M月d日 EEE HH:mm"
  @AppStorage("theme") var theme = 0
  @AppStorage("accent") var accent = Palette.jade.rawValue
  @AppStorage("surface") var surface = 0
  @AppStorage("tint") var tint = 0
  @AppStorage("scale") var scale = 1.0
  @AppStorage("range") var range = 7
  @AppStorage("dots") var dots = 3
  @AppStorage("showDone") var showDone = true
  @AppStorage("shortcut") var shortcut = 0
  @State var tab = 0
  var body: some View {
    VStack(spacing: 10) {
      Heading("叶历设置")
      Picker("", selection: $tab) {
        Text("通用").tag(0)
        Text("月历").tag(1)
        Text("外观").tag(2)
        Text("日程").tag(3)
      }.labelsHidden().pickerStyle(.segmented)
      ScrollView {
        VStack(alignment: .leading, spacing: 14) {
          switch tab {
          case 1: calendar
          case 2: appearance
          case 3: agenda
          default: general
          }
        }.toggleStyle(AlignedToggle()).controlSize(.small).padding(3).frame(
          maxWidth: .infinity, alignment: .leading)
      }.id(tab)
      Divider()
      HStack {
        Image(systemName: "leaf.fill").foregroundStyle(Color.accentColor)
        Text("Dayleaf  1.0   ·   MIT 开源").font(.caption).foregroundStyle(.secondary)
        Spacer()
        Button("退出叶历") { NSApp.terminate(nil) }.buttonStyle(.plain).font(.caption)
      }
    }
  }
  @ViewBuilder var general: some View {
    Toggle(
      "登录时启动",
      isOn: Binding(
        get: { model.launch },
        set: { flag in
          do {
            if flag {
              try SMAppService.mainApp.register()
            } else {
              try SMAppService.mainApp.unregister()
            }
            model.launch = SMAppService.mainApp.status == .enabled
            if flag && !model.launch { model.fail("请在系统设置的「登录项与扩展」中允许叶历启动。") }
          } catch { model.fail(error.localizedDescription) }
        }))
    Toggle("记住上次选择的日期", isOn: $remember)
    Toggle("24 小时制", isOn: $use24)
    Toggle("显示秒钟", isOn: $seconds)
    Picker("菜单栏", selection: $bar) {
      ForEach(Array(["仅图标", "月日与星期", "日期与时间", "农历", "公历与农历", "自定义格式"].enumerated()), id: \.offset) {
        i, t in Text(t).tag(i)
      }
    }
    if bar == 5 { TextField("M月d日 EEE HH:mm", text: $pattern).textFieldStyle(.roundedBorder) }
    Picker("全局快捷键", selection: $shortcut) {
      Text("关闭").tag(0)
      Text("⌃⌥C").tag(1)
      Text("⌥⌘C").tag(2)
      Text("⌃⌥D").tag(3)
      Text("⇧⌘Y").tag(4)
    }.onChange(of: shortcut) { model.updateShortcut() }
    Text("方向键切换天或周，空格回到今天。⌘J 跳转日期，⌘N 新建日程，⌘T 新建待办。").foregroundStyle(.secondary).fixedSize(
      horizontal: false, vertical: true)
    Divider()
    Text("桌面小组件").font(.headline)
    ForEach(Desk.allCases) { desk in
      Toggle(
        desk.rawValue,
        isOn: Binding(get: { model.visible.contains(desk) }, set: { _ in model.toggleDesk(desk) }))
    }
  }
  @ViewBuilder var calendar: some View {
    Picker("每周开始于", selection: $first) {
      ForEach(1...7, id: \.self) { i in Text("周" + Almanac.weekdays[i - 1]).tag(i) }
    }
    Toggle("显示周数", isOn: $weeks)
    Toggle("突出显示周末", isOn: $weekends)
    Divider()
    Toggle("农历与干支纪年", isOn: $lunar)
    Toggle("公历与农历节日", isOn: $festivals)
    Toggle("二十四节气", isOn: $terms)
    Toggle("放假与补班标记", isOn: $shifts)
    Text("中国大陆调休数据覆盖 2007 – 2027 年。红色「休」代表放假，蓝色「班」代表补班。").foregroundStyle(.secondary).fixedSize(
      horizontal: false, vertical: true)
  }
  @ViewBuilder var appearance: some View {
    Picker("主题", selection: $theme) {
      Text("自动").tag(0)
      Text("浅色").tag(1)
      Text("深色").tag(2)
    }.pickerStyle(.segmented)
    Picker("窗口材质", selection: $surface) {
      if #available(macOS 26.0, *) { Text("液态玻璃").tag(0) } else { Text("系统材质").tag(0) }
      Text("磨砂").tag(1)
      Text("纯色").tag(2)
    }
    Picker("背景色", selection: $tint) {
      Text("默认").tag(0)
      Text("淡青").tag(1)
      Text("暖杏").tag(2)
      Text("雾蓝").tag(3)
      Text("浅紫").tag(4)
    }
    Divider()
    Text("强调色").font(.headline)
    HStack(spacing: 12) {
      ForEach(Palette.allCases, id: \.rawValue) { p in
        Button {
          accent = p.rawValue
        } label: {
          Circle().fill(p.color).frame(width: 30, height: 30).overlay {
            if accent == p.rawValue {
              Image(systemName: "checkmark").bold().foregroundStyle(.white)
            }
          }
        }.buttonStyle(.plain).help(p.rawValue)
      }
    }
    Slider(value: $scale, in: 0.9...1.1, step: 0.05) { Text("日期字号 \(Int((scale*100).rounded()))%") }
    Button("恢复默认外观") {
      theme = 0
      surface = 0
      tint = 0
      accent = Palette.jade.rawValue
      scale = 1
    }
  }
  @ViewBuilder var agenda: some View {
    Text("系统账户").font(.headline)
    Toggle(
      "连接 macOS 日历",
      isOn: Binding(
        get: { model.connectedEvents },
        set: { value in Task { await model.connect(.event, value) } }))
    Toggle(
      "连接提醒事项",
      isOn: Binding(
        get: { model.connectedTasks },
        set: { value in Task { await model.connect(.reminder, value) } }))
    Text("连接后可查看及编辑系统日程和有截止日期的提醒。关闭连接会隐藏对应内容，系统权限可在隐私设置中撤销。").foregroundStyle(.secondary).fixedSize(
      horizontal: false, vertical: true)
    Divider()
    Toggle("显示已完成待办", isOn: $showDone)
    Picker("显示范围", selection: $range) {
      ForEach([1, 3, 7, 14, 30], id: \.self) { n in Text(n == 1 ? "当天" : "从当天起 \(n) 天").tag(n) }
    }
    Picker("日程圆点", selection: $dots) {
      Text("隐藏").tag(0)
      ForEach(1...3, id: \.self) { n in Text("最多 \(n) 个").tag(n) }
    }
  }
}

struct AlignedToggle: ToggleStyle {
  func makeBody(configuration: Configuration) -> some View {
    HStack {
      configuration.label
      Spacer()
      Toggle(isOn: configuration.$isOn) { configuration.label }.labelsHidden().toggleStyle(.switch)
    }
  }
}
