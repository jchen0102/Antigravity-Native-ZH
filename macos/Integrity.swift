import CryptoKit
import Foundation

enum Integrity {
  static let bundleID = "com.google.antigravity"
  static let launcherID = "io.github.jchen0102.antigravity-native-zh"
  static let launcherName = "Antigravity Native ZH.app"
  static let home = FileManager.default.homeDirectoryForCurrentUser
  static let installed = home.appendingPathComponent("Applications").appendingPathComponent(
    launcherName)
  static var original: URL {
    let system = URL(fileURLWithPath: "/Applications/Antigravity.app")
    if FileManager.default.fileExists(atPath: system.path) { return system }
    return home.appendingPathComponent("Applications/Antigravity.app")
  }
  static func check(_ executable: String, _ arguments: [String]) -> Bool {
    let p = Process()
    p.executableURL = URL(fileURLWithPath: executable)
    p.arguments = arguments
    p.standardOutput = FileHandle.nullDevice
    p.standardError = FileHandle.nullDevice
    do {
      try p.run()
      p.waitUntilExit()
      return p.terminationStatus == 0
    } catch { return false }
  }
  static func signed(_ app: URL, requirement: String) -> Bool {
    guard app.resolvingSymlinksInPath().path == app.path else { return false }
    return check(
      "/usr/bin/codesign", ["--verify", "--strict", "--deep", "-R=" + requirement, app.path])
  }
  static func google(_ url: URL) -> Bool {
    let req =
      #"identifier "com.google.antigravity" and anchor apple generic and certificate leaf[subject.OU] = "EQHXZ8M8AV""#
    return signed(url, requirement: req)
      && check("/usr/sbin/spctl", ["--assess", "--type", "execute", url.path])
  }
  // Finder has no interactive shell PATH. Pin the exact runtime chosen at build time.
  static func runtime(in app: URL) -> URL? {
    let record = app.appendingPathComponent("Contents/Resources/runtime.json")
    guard let bytes = try? Data(contentsOf: record),
      let map = try? JSONDecoder().decode([String: String].self, from: bytes),
      let path = map["path"], path.hasPrefix("/"),
      FileManager.default.isExecutableFile(atPath: path)
    else { return nil }
    let node = URL(fileURLWithPath: path)
    guard node.resolvingSymlinksInPath().path == path,
      let contents = try? Data(contentsOf: node, options: .mappedIfSafe)
    else { return nil }
    let digest = SHA256.hash(data: contents).map { String(format: "%02x", $0) }.joined()
    return digest == map["sha256"] ? node : nil
  }
}
