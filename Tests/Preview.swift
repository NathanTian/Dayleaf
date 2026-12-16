import AppKit

extension AppDelegate {
  func preview() {
    model.selected = Almanac.date(2026, 12, 16)!
    var r = Record.blank(model.selected)
    r.title = "年度回顾"
    r.exists = true
    var t = Record.blank(model.selected, task: true)
    t.title = "取装订好的相册"
    t.exists = true
    model.local = [r, t]
    panel = makePanel(nil)
    panel.center()
    panel.makeKeyAndOrderFront(nil)
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
      self.capture("calendar")
      self.model.select(self.model.selected.add(.month, 1))
      precondition(self.model.selected == Almanac.date(2027, 1, 16)!)
      self.model.page = .settings
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
        self.capture("settings")
        self.model.select(r.start)
        self.model.edit(r)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
          self.capture("editor")
          NSApp.terminate(nil)
        }
      }
    }
  }
  func capture(_ name: String) {
    guard let view = panel.contentView,
      let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds)
    else { return }
    view.cacheDisplay(in: view.bounds, to: rep)
    try? rep.representation(using: .png, properties: [:])?.write(
      to: URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent(
        name + ".png"))
  }
}
