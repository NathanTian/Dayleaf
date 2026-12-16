import AppKit
import Carbon.HIToolbox
import EventKit
import SwiftUI

struct Shell: View {
  @EnvironmentObject var model: Agenda
  @AppStorage("theme") var theme = 0
  @AppStorage("accent") var accent = Palette.jade.rawValue
  @AppStorage("surface") var surface = 0
  @AppStorage("tint") var tint = 0
  var desk: Desk?
  var size: CGSize
  var shape: RoundedRectangle { RoundedRectangle(cornerRadius: 23, style: .continuous) }
  @ViewBuilder var sheet: some View {
    if let desk {
      VStack(spacing: 9) {
        Navigation(desk: desk)
        if desk != .list { MonthGrid(fortnight: desk == .two, compact: true) }
        if desk != .month {
          Divider()
          AgendaList(desk: desk)
        }
        Spacer(minLength: 0)
      }
    } else {
      switch model.page {
      case .calendar: MainView()
      case .settings: SettingsView()
      case .edit: Editor(r: $model.draft)
      case .jump: JumpView(target: model.selected)
      }
    }
  }
  var body: some View {
    let hue = Palette(rawValue: accent)?.color ?? .teal
    let layer: [Color] = [.clear, .mint, .orange, .blue, .purple]
    sheet.padding(.horizontal, 16).padding(.vertical, 14)
      .frame(width: size.width, height: size.height)
      .background {
        let wash = layer[tint].opacity(0.115)
        if #available(macOS 26.0, *), surface == 0 {
          shape.fill(Color(nsColor: .windowBackgroundColor).opacity(0.64)).overlay(shape.fill(wash))
            .glassEffect(.regular, in: shape)
        } else if surface == 2 {
          shape.fill(Color(nsColor: .windowBackgroundColor)).overlay(shape.fill(wash))
        } else {
          shape.fill(.regularMaterial).overlay(shape.fill(wash))
        }
      }.clipShape(shape)
      .overlay(shape.strokeBorder(.primary.opacity(0.09), lineWidth: 0.8))
      .accentColor(hue).tint(hue)
      .environment(\.locale, Locale(identifier: "zh_CN"))
      .modifier(Theme(value: theme))
      .alert(
        item: Binding(
          get: { desk == nil ? model.alert : nil }, set: { if desk == nil { model.alert = $0 } })
      ) { m in
        Alert(title: Text("叶历"), message: Text(m.text), dismissButton: .default(Text("好")))
      }
  }
}
struct Theme: ViewModifier {
  let value: Int
  @ViewBuilder func body(content: Content) -> some View {
    if value == 0 {
      content
    } else {
      content.environment(\.colorScheme, value == 1 ? .light : .dark)
    }
  }
}

final class LeafPanel: NSPanel {
  override var canBecomeKey: Bool { true }
  override var canBecomeMain: Bool { true }
  override func performKeyEquivalent(with event: NSEvent) -> Bool {
    if event.modifierFlags.intersection(.deviceIndependentFlagsMask) == .command,
      let key = event.charactersIgnoringModifiers,
      let action = ["v": "paste:", "c": "copy:", "x": "cut:", "a": "selectAll:", "z": "undo:"][key],
      NSApp.sendAction(Selector(action), to: nil, from: self)
    {
      return true
    }
    return super.performKeyEquivalent(with: event)
  }
}

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
  static let standard = UserDefaults.standard
  let model: Agenda
  var status: NSStatusItem!
  var panel: LeafPanel!
  var desktops = [Desk: LeafPanel]()
  var keyMonitor: Any?
  var outsideMonitor: Any?
  var hotKey: EventHotKeyRef?
  var clock: Timer?
  var lastDay = Date().midnight
  var lastText = ""
  override init() {
    #if PREVIEW
      model = Agenda(preview: true)
    #else
      model = Agenda()
    #endif
    super.init()
  }
  var pendingDate: Date?
  func application(_ application: NSApplication, open urls: [URL]) {
    guard let url = urls.first, url.scheme == "dayleaf", url.host == "date" else { return }
    let fields = url.lastPathComponent.split(separator: "-").compactMap { Int($0) }
    guard fields.count == 3, let day = Almanac.date(fields[0], fields[1], fields[2]) else { return }
    guard panel != nil else {
      pendingDate = day
      return
    }
    if model.page != .edit {
      model.select(day)
      model.page = .calendar
    }
    show(reset: false)
  }
  func applicationDidFinishLaunching(_ notification: Notification) {
    #if PREVIEW
      if model.isPreview {
        preview()
        return
      }
    #endif
    let d = Self.standard
    d.register(defaults: ["bar": 1, "use24": true, "pattern": "M月d日 EEE HH:mm"])
    status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    if let button = status.button {
      button.image = NSImage(systemSymbolName: "leaf.fill", accessibilityDescription: "叶历 Dayleaf")
      button.imagePosition = .imageLeading
      button.toolTip = "叶历 Dayleaf · 右键打开菜单"
      button.target = self
      button.action = #selector(statusClick)
      button.sendAction(on: [.leftMouseUp, .rightMouseUp])
    }
    panel = makePanel(nil)
    panel.delegate = self
    model.showPanel = { [weak self] in
      if self?.panel.isVisible == false { self?.show(reset: false) }
    }

    model.toggleDesk = { [weak self] desk in self?.toggle(desk) }
    model.updateShortcut = { [weak self] in self?.register() }
    for desk in Desk.allCases where d.bool(forKey: "desk" + desk.rawValue) { toggle(desk) }
    keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in
      guard let self, self.panel.isKeyWindow, self.panel.attachedSheet == nil else { return e }
      return self.handle(e) ? nil : e
    }
    outsideMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown])
    { [weak self] _ in self?.dismissIfNeeded() }
    NotificationCenter.default.addObserver(
      self, selector: #selector(refresh), name: .EKEventStoreChanged, object: model.store)
    NotificationCenter.default.addObserver(
      self, selector: #selector(update), name: UserDefaults.didChangeNotification, object: nil)
    NotificationCenter.default.addObserver(
      self, selector: #selector(zoneChanged), name: NSNotification.Name.NSSystemTimeZoneDidChange,
      object: nil)
    NSWorkspace.shared.notificationCenter.addObserver(
      self, selector: #selector(refresh), name: NSWorkspace.didWakeNotification, object: nil)
    clock = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
      MainActor.assumeIsolated { self?.update() }
    }
    InstallEventHandler(
      GetApplicationEventTarget(),
      { _, event, context in
        guard let context, let event else { return OSStatus(eventNotHandledErr) }
        var id = EventHotKeyID()
        GetEventParameter(
          event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
          MemoryLayout<EventHotKeyID>.size, nil, &id)
        if id.signature != 0x444c_4546 { return OSStatus(eventNotHandledErr) }
        let app = Unmanaged<AppDelegate>.fromOpaque(context).takeUnretainedValue()
        MainActor.assumeIsolated { app.togglePanel() }
        return noErr
      }, 1,
      [
        EventTypeSpec(
          eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
      ], Unmanaged.passUnretained(self).toOpaque(), nil)
    register()
    update()
    if let pendingDate {
      model.select(pendingDate)
      show(reset: false)
    } else if !d.bool(forKey: "welcome1") {
      d.set(true, forKey: "welcome1")
      show()
    }
  }
  func register() {
    if let hotKey {
      UnregisterEventHotKey(hotKey)
      self.hotKey = nil
    }
    let options = [
      (0, 0), (kVK_ANSI_C, controlKey | optionKey), (kVK_ANSI_C, cmdKey | optionKey),
      (kVK_ANSI_D, controlKey | optionKey), (kVK_ANSI_Y, cmdKey | shiftKey),
    ]
    let index = Self.standard.integer(forKey: "shortcut")
    guard index > 0, options.indices.contains(index) else { return }
    let info = options[index]
    let error = RegisterEventHotKey(
      UInt32(info.0), UInt32(info.1), EventHotKeyID(signature: 0x444c_4546, id: 1),
      GetApplicationEventTarget(), 0, &hotKey)
    if error != noErr {
      Self.standard.set(0, forKey: "shortcut")
      model.fail("此快捷键无法注册，请选择其他组合。")
    }
  }
  @objc func zoneChanged() {
    Almanac.reset()
    model.select(Date())
    refresh()
  }
  @objc func refresh() {
    model.refresh()
    update()
  }
  @objc func update() {
    guard let button = status?.button else { return }
    let d = Self.standard
    let now = Date()
    if lastDay != now.midnight {
      if model.selected == lastDay { model.select(now) }
      lastDay = now.midnight
      model.refresh()
    }
    let pattern = d.string(forKey: "pattern") ?? ""
    let bar = d.integer(forKey: "bar")
    let sec = d.bool(forKey: "seconds")
    let signature =
      String(Int(now.timeIntervalSince1970) / (sec || bar == 5 ? 1 : 60))
      + "-\(bar)-\(sec)-\(d.bool(forKey:"use24"))-\(pattern)-\(TimeZone.current.identifier)"
    if signature == lastText { return }
    lastText = signature
    let lunar = String(Almanac.describe(now).lunarFull.split(separator: " ").last ?? "")
    let time = (d.bool(forKey: "use24") ? "HH:mm" : "ah:mm") + (sec ? ":ss" : "")
    let label: String
    switch bar {
    case 0: label = ""
    case 2: label = now.format("M月d日 EEE " + time)
    case 3: label = lunar
    case 4: label = now.format("M月d日") + " " + lunar
    case 5: label = String(now.format(String(pattern.prefix(48))).prefix(34))
    default: label = now.format("M月d日 EEE")
    }
    button.title = label.isEmpty ? "" : " " + label
  }
  func makePanel(_ desk: Desk?) -> LeafPanel {
    let height: CGFloat = desk == .month ? 340 : desk == nil ? 570 : 395
    let size = CGSize(width: 362, height: height)
    let w = LeafPanel(
      contentRect: CGRect(origin: .zero, size: size),
      styleMask: [.borderless, .fullSizeContentView], backing: .buffered, defer: false)
    w.isReleasedWhenClosed = false
    w.hidesOnDeactivate = false
    w.isMovableByWindowBackground = true
    w.title = desk?.rawValue ?? "叶历 Dayleaf"
    w.isOpaque = false
    w.backgroundColor = .clear
    w.hasShadow = true
    w.level =
      desk == nil
      ? .floating : NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
    w.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
    let host = NSHostingView(rootView: Shell(desk: desk, size: size).environmentObject(model))
    host.sizingOptions = []
    host.frame = CGRect(origin: .zero, size: size)
    w.contentView = host
    return w
  }
  func toggle(_ desk: Desk) {
    if let existing = desktops.removeValue(forKey: desk) {
      existing.orderOut(nil)
      model.visible.remove(desk)
    } else {
      let w = makePanel(desk)
      let screen = NSScreen.main?.visibleFrame ?? .zero
      let n = Desk.allCases.firstIndex(of: desk) ?? 0
      w.setFrameTopLeftPoint(
        NSPoint(x: max(screen.minX + 15, screen.maxX - CGFloat(n + 1) * 380), y: screen.maxY - 18))
      w.setFrameAutosaveName("Dayleaf-" + desk.rawValue)
      w.orderFrontRegardless()
      desktops[desk] = w
      model.visible.insert(desk)
    }
    Self.standard.set(model.visible.contains(desk), forKey: "desk" + desk.rawValue)
  }
  @objc func statusClick() {
    if NSApp.currentEvent?.type == .rightMouseUp {
      let menu = NSMenu()
      for (title, action) in [
        ("打开叶历", #selector(openCalendar)), ("设置…", #selector(settings)), ("退出叶历", #selector(quit)),
      ] {
        let item = menu.addItem(withTitle: title, action: action, keyEquivalent: "")
        item.target = self
      }
      status.menu = menu
      status.button?.performClick(nil)
      status.menu = nil
    } else {
      togglePanel()
    }
  }
  @objc func openCalendar() { show() }
  @objc func settings() {
    show(reset: false)
    model.page = .settings
  }
  @objc func quit() { NSApp.terminate(nil) }
  func togglePanel() { if panel.isVisible { hide() } else { show() } }
  func show(reset: Bool = true) {
    if reset && model.page == .calendar && !Self.standard.bool(forKey: "remember") {
      model.select(Date())
    }
    model.refresh()
    let screen = status.button?.window?.screen ?? NSScreen.main
    if let bounds = screen?.visibleFrame {
      let x = status.button?.window?.frame.midX ?? bounds.maxX
      panel.setFrameTopLeftPoint(
        NSPoint(
          x: min(
            bounds.maxX - panel.frame.width - 6, max(bounds.minX + 6, x - panel.frame.width / 2)),
          y: bounds.maxY - 5))
    }
    NSApp.activate(ignoringOtherApps: true)
    panel.makeKeyAndOrderFront(nil)
  }
  func hide() { panel.orderOut(nil) }
  func dismissIfNeeded() {
    if panel.isVisible && !model.pinned && model.page == .calendar && panel.attachedSheet == nil {
      hide()
    }
  }
  func windowDidResignKey(_ notification: Notification) { if !NSApp.isActive { dismissIfNeeded() } }
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
    show()
    return true
  }
  func handle(_ e: NSEvent) -> Bool {
    if e.keyCode == 53 {
      if model.page == .calendar { hide() } else { model.page = .calendar }
      return true
    }
    if e.modifierFlags.contains(.command) {
      if e.charactersIgnoringModifiers == "q" {
        quit()
        return true
      }
      guard model.page == .calendar else { return false }
      switch e.charactersIgnoringModifiers {
      case ",": model.page = .settings
      case "j": model.page = .jump
      case "n": model.edit(.blank(model.selected))
      case "t": model.edit(.blank(model.selected, task: true))
      default: return false
      }
      return true
    }
    guard model.page == .calendar else { return false }
    switch e.keyCode {
    case 49: model.select(Date())
    case 123, 124:
      model.select(
        model.selected.add(
          e.modifierFlags.contains(.option) ? .month : .day, e.keyCode == 123 ? -1 : 1))
    case 125, 126: model.select(model.selected.add(.day, e.keyCode == 125 ? 7 : -7))
    default: return false
    }
    return true
  }
}
