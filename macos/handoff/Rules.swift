import Foundation

// A downloaded update alone is not enough. Require one complete ShipIt transaction
// including its explicit relaunch of this exact application, ordered by log line.
enum ShipIt {
  struct Receipt {
    let installed: Date
    let started: Date
  }
  static let timestamp: DateFormatter = {
    let f = DateFormatter()
    f.locale = Locale(identifier: "en_US_POSIX")
    f.timeZone = .current
    f.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"
    return f
  }()
  static let pattern = try! NSRegularExpression(
    pattern: #"^(.{23}) ShipIt\[([0-9]+):[0-9]+\] (.*)$"#)

  static func latest(_ text: String, target: String) -> (begin: Date?, receipt: Receipt?) {
    var installer: String?
    var launchPID: String?
    var begin: Date?
    var completed: Date?
    var started: Date?
    var requested = false
    var correctTarget = false
    for line in text.components(separatedBy: "\n") where line.contains(" ShipIt[") {
      let ns = line as NSString
      guard let m = pattern.firstMatch(in: line, range: NSRange(location: 0, length: ns.length)),
        let date = timestamp.date(from: ns.substring(with: m.range(at: 1)))
      else { continue }
      let pid = ns.substring(with: m.range(at: 2))
      let msg = ns.substring(with: m.range(at: 3))
      if msg == "Beginning installation" {
        begin = date
        installer = pid
        launchPID = nil
        completed = nil
        started = nil
        requested = false
        correctTarget = false
      } else if pid == installer {
        if msg == "On main thread and launching: " + target { correctTarget = true }
        if msg == "Installation completed successfully" { completed = date }
        if msg.hasPrefix("New ShipIt pid: ") { launchPID = String(msg.dropFirst(16)) }
      } else if pid == launchPID && correctTarget {
        if msg == "Detected this as a launch request" { requested = true }
        if requested && msg == "Successfully launched application at " + target { started = date }
      }
    }
    if let first = begin, let done = completed, let last = started,
      done >= first, last >= done, last.timeIntervalSince(first) < 180
    {
      return (begin, Receipt(installed: done, started: last))
    }
    return (begin, nil)
  }
}

func newer(_ new: String, than old: String) -> Bool {
  func parts(_ s: String) -> [Int]? {
    let p = s.split(separator: ".", omittingEmptySubsequences: false)
    let n = p.compactMap { Int($0) }
    guard (2...4).contains(p.count), p.count == n.count, n.allSatisfy({ $0 >= 0 }) else {
      return nil
    }
    return n + Array(repeating: 0, count: 4 - n.count)
  }
  guard let lhs = parts(new), let rhs = parts(old) else { return false }
  return rhs.lexicographicallyPrecedes(lhs)
}

struct Conditions {
  var receipt: ShipIt.Receipt
  var appLaunch: Date
  var version: String
  var previous: String
  var count = 1
  var exactPath = true
  var translated = false
  var userInteracted = false
  var verified = false
  func eligible(at now: Date) -> Bool {
    let age = now.timeIntervalSince(receipt.started)
    return verified && count == 1 && exactPath && !translated && !userInteracted
      && newer(version, than: previous) && 0...15 ~= age
      && abs(appLaunch.timeIntervalSince(receipt.started)) <= 4
      && appLaunch >= receipt.installed.addingTimeInterval(-0.5)
      && (0...18).contains(now.timeIntervalSince(appLaunch))
  }
}
