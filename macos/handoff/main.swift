import AppKit
import Darwin

let home = FileManager.default.homeDirectoryForCurrentUser
let dataDir = home.appendingPathComponent("Library/Application Support/AntigravityNativeZH")
let state = dataDir.appendingPathComponent("last-version")
let shipLog = home.appendingPathComponent(
  "Library/Caches/com.google.antigravity.ShipIt/ShipIt_stderr.log")
let systemApp = Integrity.original
let localApp = Integrity.installed
let appID = Integrity.bundleID
let launcherID = Integrity.launcherID

func launcherOK() -> Bool {
  guard
    let pin = try? String(
      contentsOf: dataDir.appendingPathComponent("launcher.cdhash"), encoding: .utf8
    )
    .trimmingCharacters(in: .whitespacesAndNewlines),
    pin.count == 40, pin.allSatisfy({ $0.isHexDigit })
  else { return false }
  let rule = #"identifier "\#(launcherID)" and cdhash H"\#(pin)""#
  return Integrity.signed(localApp, requirement: rule) && Integrity.runtime(in: localApp) != nil
}
func preflight() -> Bool { launcherOK() && Integrity.google(systemApp) }

func version() -> String? {
  let file = systemApp.appendingPathComponent("Contents/Info.plist")
  guard let data = try? Data(contentsOf: file),
    let info = try? PropertyListSerialization.propertyList(from: data, format: nil)
      as? [String: Any],
    info["CFBundleIdentifier"] as? String == appID
  else { return nil }
  return info["CFBundleShortVersionString"] as? String
}
func previous() -> String {
  (try? String(contentsOf: state, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines))
    ?? ""
}
func tail() -> String {
  guard let f = try? FileHandle(forReadingFrom: shipLog) else { return "" }
  defer { try? f.close() }
  do {
    let end = try f.seekToEnd()
    try f.seek(toOffset: end > 65536 ? end - 65536 : 0)
    return String(decoding: try f.read(upToCount: 65536) ?? Data(), as: UTF8.self)
  } catch { return "" }
}
func live(_ id: String) -> [NSRunningApplication] {
  NSRunningApplication.runningApplications(withBundleIdentifier: id).filter {
    !$0.isTerminated && $0.processIdentifier > 0 && getpgid($0.processIdentifier) != -1
  }
}
// An app started directly can have a nil Launch Services launchDate.
func launchTime(_ app: NSRunningApplication) -> Date? {
  var info = proc_bsdinfo()
  let size = Int32(MemoryLayout<proc_bsdinfo>.size)
  if proc_pidinfo(app.processIdentifier, PROC_PIDTBSDINFO, 0, &info, size) == size,
    info.pbi_start_tvsec > 0
  {
    return Date(
      timeIntervalSince1970: Double(info.pbi_start_tvsec) + Double(info.pbi_start_tvusec)
        / 1_000_000)
  }
  return app.launchDate
}
func spin(_ sec: Double) { RunLoop.current.run(until: Date().addingTimeInterval(sec)) }
func note(_ message: String) {
  let info = ISO8601DateFormatter().string(from: Date()) + " " + message + "\n"
  try? info.write(
    to: dataDir.appendingPathComponent("last-result.txt"), atomically: true, encoding: .utf8)
}
func interaction(_ app: NSRunningApplication, since date: Date) -> Bool {
  guard app.isActive else { return false }
  let elapsed = Date().timeIntervalSince(date)
  // Only elapsed intervals, no input capture, event hooks or accessibility access.
  return [CGEventType.keyDown, .leftMouseDown, .rightMouseDown, .otherMouseDown].contains {
    let t = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: $0)
    return t > 0 && t < elapsed
  }
}
func requestOpen(_ url: URL) -> Bool {
  var result: Bool?
  let cfg = NSWorkspace.OpenConfiguration()
  cfg.activates = true
  NSWorkspace.shared.openApplication(at: url, configuration: cfg) { app, error in
    DispatchQueue.main.async { result = app != nil && error == nil }
  }
  let end = Date().addingTimeInterval(12)
  while result == nil && Date() < end { spin(0.1) }
  return result == true
}

func handle() {
  // launchd serializes events for this user. A durable version marker prevents
  // retries even if another file notification arrives as the app quits.
  guard FileManager.default.fileExists(atPath: state.path) else { return }
  var event = ShipIt.latest(
    tail(), target: URL(fileURLWithPath: systemApp.path, isDirectory: true).absoluteString)
  if let first = event.begin, event.receipt == nil,
    (0...90).contains(Date().timeIntervalSince(first))
  {
    let until = Date().addingTimeInterval(75)
    while event.receipt == nil && Date() < until {
      spin(0.4)
      event = ShipIt.latest(
        tail(), target: URL(fileURLWithPath: systemApp.path, isDirectory: true).absoluteString)
      if event.begin != first { return }
    }
  }
  guard let receipt = event.receipt, (0...15).contains(Date().timeIntervalSince(receipt.started)),
    let target = version(), newer(target, than: previous())
  else { return }
  guard preflight() else {
    note("签名或运行环境校验未通过，保留官方窗口。")
    return
  }
  let deadline = receipt.started.addingTimeInterval(14)
  var candidate: NSRunningApplication?
  while Date() < deadline {
    let apps = live(appID)
    if !live(launcherID).isEmpty {
      if Date().timeIntervalSince(receipt.started) < 2 {
        spin(0.2)
        continue
      }
      note("中文启动器已在运行，跳过。")
      return
    }
    if apps.count > 1 { return }
    if let app = apps.first, app.isFinishedLaunching, let date = launchTime(app),
      Date().timeIntervalSince(date) > 1.0
    {
      candidate = app
      break
    }
    spin(0.2)
  }
  guard let app = candidate, let start = launchTime(app), let path = app.bundleURL?.path else {
    note("未匹配到刚更新的完整窗口，跳过。")
    return
  }
  let current = live(appID)
  let gate = Conditions(
    receipt: receipt, appLaunch: start, version: target, previous: previous(),
    count: current.count,
    exactPath: path == systemApp.path && current.first?.processIdentifier == app.processIdentifier,
    translated: !live(launcherID).isEmpty, userInteracted: interaction(app, since: start),
    verified: true)
  guard gate.eligible(at: Date()), version() == target else {
    note("窗口不匹配或已经开始使用，保留当前窗口。")
    return
  }
  do { try target.write(to: state, atomically: true, encoding: .utf8) } catch { return }
  guard app.terminate() else {
    note("系统未接受正常退出请求，保留官方窗口。")
    return
  }
  let stop = Date().addingTimeInterval(25)
  while Date() < stop && !app.isTerminated && getpgid(app.processIdentifier) != -1 { spin(0.2) }
  spin(0.65)
  guard live(appID).isEmpty, live(launcherID).isEmpty, version() == target else {
    note("原版仍在运行或已被重新打开，停止切换。")
    return
  }
  if launcherOK() && requestOpen(localApp) {
    let timeout = Date().addingTimeInterval(20)
    while Date() < timeout && live(appID).isEmpty { spin(0.25) }
    if !live(appID).isEmpty {
      note("已通过中文启动器重新打开 " + target)
      return
    }
    if !live(launcherID).isEmpty {
      note("已打开中文启动器，等待其完成。")
      return
    }
  }
  if live(appID).isEmpty && Integrity.google(systemApp) { _ = requestOpen(systemApp) }
  note("启动器未启动，尝试恢复官方窗口。")
}

let argv = Array(CommandLine.arguments.dropFirst())
if argv == ["--diagnose"] {
  let receipt = ShipIt.latest(
    tail(), target: URL(fileURLWithPath: systemApp.path, isDirectory: true).absoluteString
  ).receipt
  print("version", version() ?? "?", "baseline", previous(), "history", receipt != nil)
  print("preflight", preflight())
  print("official windows", live(appID).count, "launchers", live(launcherID).count)
} else if argv == ["--after-update"] {
  handle()
} else {
  exit(64)
}
