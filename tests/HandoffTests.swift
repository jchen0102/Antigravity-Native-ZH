import Foundation

@main struct Tests {
  static func main() throws {
    let target = "file:///Applications/Antigravity.app/"
    let text = """
      2025-01-07 10:05:00.000 ShipIt[101:123] Beginning installation
      2025-01-07 10:05:00.100 ShipIt[101:123] On main thread and launching: file:///Applications/Antigravity.app/
      2025-01-07 10:05:00.300 ShipIt[101:123] Installation completed successfully
      2025-01-07 10:05:00.400 ShipIt[101:123] New ShipIt pid: 201
      2025-01-07 10:05:00.500 ShipIt[201:222] Detected this as a launch request
      2025-01-07 10:05:00.600 ShipIt[201:222] Successfully launched application at file:///Applications/Antigravity.app/
      """
    func latest(_ log: String) -> (begin: Date?, receipt: ShipIt.Receipt?) {
      ShipIt.latest(log, target: target)
    }
    var total = 0
    func check(_ message: String, _ test: Bool) {
      precondition(test, message)
      print("OK", message)
      total += 1
    }
    let r = latest(text).receipt!
    let now = r.started.addingTimeInterval(2)
    let test = Conditions(
      receipt: r, appLaunch: r.started.addingTimeInterval(-0.1), version: "2.41.2",
      previous: "2.41.1", verified: true)
    check("模拟完整升级事件可识别", test.eligible(at: now))
    check("旧日志不能触发", !test.eligible(at: now.addingTimeInterval(60)))
    check(
      "只下载不触发", latest(text.components(separatedBy: "Beginning installation")[0]).receipt == nil)
    check(
      "未安装完成不触发",
      latest(
        text.replacingOccurrences(
          of: "Installation completed successfully", with: "Installation failed")
      ).receipt == nil)
    check(
      "更新后未要求启动不触发",
      latest(text.replacingOccurrences(of: "On main thread and launching:", with: "Skipping:"))
        .receipt == nil)
    check(
      "更新器没有成功打开应用不触发",
      latest(
        text.replacingOccurrences(
          of: "Successfully launched application", with: "Failed to launch application")
      ).receipt == nil)
    check(
      "其他应用不触发",
      latest(text.replacingOccurrences(of: "Antigravity.app/", with: "Other.app/")).receipt == nil)
    check(
      "不使用旧的安装事务",
      latest(
        text + "\n" + ShipIt.timestamp.string(from: now)
          + " ShipIt[111:222] Beginning installation\n"
      ).receipt == nil)
    check(
      "不接受非本次更新的启动请求",
      latest(text.replacingOccurrences(of: "New ShipIt pid: ", with: "New ShipIt pid: 911")).receipt
        == nil)
    func reject(_ s: String, _ change: (inout Conditions) -> Void) {
      var c = test
      change(&c)
      check(s, !c.eligible(at: now))
    }
    reject("同版本不重复") { $0.previous = $0.version }
    reject("不接管降级") { $0.previous = "2.42.0" }
    reject("中文已运行") { $0.translated = true }
    reject("切换前已有用户操作") { $0.userInteracted = true }
    reject("手动较晚打开原版") { $0.appLaunch = r.started.addingTimeInterval(6) }
    reject("已经运行的窗口") { $0.appLaunch = r.started.addingTimeInterval(-30) }
    reject("多个原版进程") { $0.count = 2 }
    reject("无窗口") { $0.count = 0 }
    reject("未通过签名检查") { $0.verified = false }
    reject("非安装路径") { $0.exactPath = false }
    reject("无法读取版本") { $0.previous = "" }
    check("将来版本递增", newer("2.42.0", than: "2.41.2") && newer("2.41.10", than: "2.41.9"))
    check("错过启动时间就放弃", !test.eligible(at: now.addingTimeInterval(20)))
    print(total, "checks passed")
  }
}
