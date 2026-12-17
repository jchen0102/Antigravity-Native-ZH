import AppKit

@main
final class Launcher: NSObject, NSApplicationDelegate {
  private let helper = Process()
  private let pipe = Pipe()
  private var buffer = ""
  private var pid: pid_t?
  private var showingAlert = false
  private lazy var indicator = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

  // Report only the most recently detected mode. No profile or page data is persisted.
  private func showMode(_ mode: String) {
    let text: String
    switch mode {
    case "native": text = "原生简体中文"
    case "community": text = "社区翻译"
    case "already-zh": text = "已显示中文，来源未确认"
    case "other-language": text = "保留当前语言"
    case "waiting": text = "未确认界面语言"
    default: text = "正在检测界面语言…"
    }
    let title = "Antigravity Native ZH"
    indicator.button?.title = "文"
    indicator.button?.toolTip = title + " · " + text
    let menu = NSMenu()
    menu.addItem(withTitle: title, action: nil, keyEquivalent: "")
    menu.addItem(withTitle: "最近检测 · " + text, action: nil, keyEquivalent: "")
    menu.addItem(.separator())
    let item = menu.addItem(withTitle: "显示 Antigravity", action: #selector(reveal), keyEquivalent: "")
    item.target = self
    indicator.menu = menu
  }

  static func main() {
    let app = NSApplication.shared
    let delegate = Launcher()
    app.delegate = delegate
    withExtendedLifetime(delegate) { app.run() }
  }

  private var running: NSRunningApplication? {
    NSRunningApplication.runningApplications(withBundleIdentifier: Integrity.bundleID)
      .first { !$0.isTerminated && $0.processIdentifier > 0 && getpgid($0.processIdentifier) != -1 }
  }
  private func alert(_ title: String, _ detail: String) {
    guard !showingAlert else { return }
    showingAlert = true
    NSApp.activate(ignoringOtherApps: true)
    let dialog = NSAlert()
    dialog.messageText = title
    dialog.informativeText = detail
    dialog.runModal()
    showingAlert = false
  }
  private func finish(_ message: String, _ detail: String) {
    alert(message, detail)
    NSApp.terminate(nil)
  }
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
    reveal()
    return false
  }
  @objc private func reveal() {
    if let app = running, app.processIdentifier == pid {
      app.unhide()
      app.activate(options: [.activateAllWindows])
      if app.bundleURL?.path == Integrity.original.path {
        NSWorkspace.shared.open(Integrity.original)
      }
    }
  }
  func applicationDidFinishLaunching(_ notification: Notification) {
    if running != nil {
      finish("Antigravity 已在运行", "请先保存工作，等待任务完成，再用 ⌘Q 退出原版并重新打开本启动器。")
      return
    }
    let bundle = Bundle.main.bundleURL
    guard let node = Integrity.runtime(in: bundle) else {
      finish("Node.js 已更换或不可用", "请用本机可信的 Node.js 22 或更高版本重新构建启动器。")
      return
    }
    // The helper verifies the official bundle before spawning it.
    let script = bundle.appendingPathComponent("Contents/Resources/src/start.cjs")
    helper.executableURL = node
    helper.arguments = [script.path]
    helper.environment = ProcessInfo.processInfo.environment.filter { key, _ in
      !["NODE_", "DYLD_", "ELECTRON_"].contains(where: { key.hasPrefix($0) })
    }
    helper.currentDirectoryURL = URL(fileURLWithPath: "/")
    helper.standardInput = FileHandle.nullDevice
    helper.standardOutput = pipe
    helper.standardError = FileHandle.nullDevice
    pipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
      let data = handle.availableData
      if data.isEmpty {
        handle.readabilityHandler = nil
        return
      }
      let text = String(decoding: data, as: UTF8.self)
      DispatchQueue.main.async { self?.receive(text) }
    }
    helper.terminationHandler = { [weak self] _ in
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
        guard let owner = self, !owner.showingAlert else { return }
        if owner.pid == nil {
          owner.finish("启动失败", "请在源码目录中执行 npm run doctor 检查环境。")
        } else {
          NSApp.terminate(nil)
        }
      }
    }
    do { try helper.run() } catch { finish("无法启动 Node.js", "请检查本机构建环境。") }
  }
  private func receive(_ text: String) {
    buffer += text
    while let newline = buffer.firstIndex(of: "\n") {
      let line = String(buffer[..<newline])
      buffer.removeSubrange(...newline)
      if line.hasPrefix("pid ") {
        pid = Int32(line.dropFirst(4))
        showMode("starting")
      }
      if line == "failed" {
        finish("未能安全启动原版", "请检查 Google 原版安装位置与签名。可在源码目录执行 npm run doctor。")
        return
      }
      if line.hasPrefix("ready ") {
        showMode(String(line.dropFirst(6)))
        if let active = running, active.processIdentifier == pid {
          active.activate(options: [.activateAllWindows])
        }
      }
      if line == "waiting" && helper.isRunning {
        showMode("waiting")
        alert("未能确认中文界面", "原版会继续运行。请在任务完成后退出，再试一次。")
        if !helper.isRunning { NSApp.terminate(nil) }
      }
    }
  }
}
