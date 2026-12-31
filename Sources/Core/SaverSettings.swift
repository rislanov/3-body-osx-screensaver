import Darwin
import Foundation

/// Preview publishes only on Apply. The system host can read this file but only
/// writes to its own ScreenSaverDefaults, never to Preview's preferences.
struct SaverSettings {
  let url: URL?
  private static let optionsKey = "saverOptions"
  private static let lastApplyKey = "lastReadableApply"
  private static let maxBytes = 64 * 1024

  // The Preview lifecycle harness and the loaded saver are separate modules.
  // Both must use the same isolated file and defaults domain during a test.
  static var lifecycleID: String { "ThreeBodyLifecycle-\(ProcessInfo.processInfo.processIdentifier)" }
  static var lifecycleURL: URL {
    FileManager.default.temporaryDirectory.appendingPathComponent(lifecycleID)
      .appendingPathComponent("applied.json")
  }

  static let current: SaverSettings = {
    if CommandLine.arguments.contains("--lifecycle-test") {
      return SaverSettings(url: lifecycleURL)
    }
    // Foundation's home directory inside legacyScreenSaver is its container.
    var account = passwd()
    var result: UnsafeMutablePointer<passwd>?
    var buffer = [CChar](repeating: 0, count: 16_384)
    let home = buffer.withUnsafeMutableBufferPointer { bytes -> String? in
      guard getpwuid_r(getuid(), &account, bytes.baseAddress, bytes.count, &result) == 0,
        result != nil, let path = account.pw_dir else { return nil }
      return String(cString: path)
    }
    return SaverSettings(url: home.map {
      URL(fileURLWithPath: $0, isDirectory: true)
        .appendingPathComponent("Library/Application Support/studio.threebody.saver/applied-v1.json")
    })
  }()

  struct Configuration: Codable, Equatable {
    let revision: UUID?
    var settings: Settings
  }

  // The host can only write inside its sandbox. An Options handoff is a
  // preview hint, never permission to publish or change ScreenSaverDefaults.
  struct Preview: Equatable {
    let settings: Settings
    let effective: Configuration?
    static let draftKey = "keepPreviewDraft"

    static func keep(_ settings: Settings, in defaults: UserDefaults) {
      settings.save(defaults)
      defaults.set(true, forKey: draftKey)
    }
  }

  // The original panel baseline is for detecting conflicts on Apply. The
  // user's draft must be compared against the latest settings instead.
  @discardableResult
  func saveDraft(_ value: Settings, in defaults: UserDefaults, options: Data?) -> Preview {
    let latest = preview(in: defaults, options: options).effective
    value.save(defaults)
    let draft = Draft(initial: value, published: latest?.settings)
    defaults.set(latest == nil || draft.differsFromPublication(value), forKey: Preview.draftKey)
    return Preview(settings: value.forStorage, effective: latest)
  }

  func preview(in defaults: UserDefaults, options: Data?) -> Preview {
    let key = "lastSeenSaverConfiguration"
    func decode(_ data: Data?) -> Configuration? {
      guard let data, data.count <= Self.maxBytes,
        var config = try? JSONDecoder().decode(Configuration.self, from: data)
      else { return nil }
      config.settings = config.settings.forStorage
      return config
    }
    let applied = snapshot()
    let cached = decode(defaults.data(forKey: key))
    let current: Configuration?
    if let hint = decode(options), hint.revision == applied?.revision,
      applied != nil || (cached?.revision == nil && currentRevisionMatches(nil)) {
      current = hint
    } else if let applied, applied.revision != cached?.revision {
      current = applied
    } else {
      current = cached ?? applied
    }
    if current != cached, let current, let data = try? JSONEncoder().encode(current) {
      defaults.set(data, forKey: key)
    }

    let local = Settings.load(defaults)
    // On upgrade preserve local edits made before explicit draft tracking.
    let keep: Bool
    if let explicit = defaults.object(forKey: Preview.draftKey) as? Bool {
      keep = explicit
    } else if let applied {
      // Older Preview builds could only match their own Apply. Matching
      // a later Options edit does not mean a local draft was discarded.
      keep = defaults.data(forKey: "configuration") != nil
        && Draft(initial: local, published: applied.settings).differsFromPublication(local)
      defaults.set(keep, forKey: Preview.draftKey)
    } else {
      // A missing snapshot may be temporary. Recheck on the next read.
      keep = defaults.data(forKey: "configuration") != nil
    }
    return Preview(settings: keep ? local : current?.settings ?? local, effective: current)
  }

  var lastPublished: Settings? { snapshot()?.settings }

  enum Installation {
    case missing, outdated, mixed, ready

    init(builds: [Int]) {
      // Build 27 introduced support for Preview's published configuration.
      if builds.isEmpty {
        self = .missing
      } else if builds.allSatisfy({ $0 >= 27 }) {
        self = .ready
      } else {
        self = builds.contains(where: { $0 >= 27 }) ? .mixed : .outdated
      }
    }
  }

  struct Draft {
    let initial: Settings
    let published: Settings?

    private func normalized(_ settings: Settings) -> Settings {
      var result = settings.forStorage
      if result.randomizeStart != false {
        result.randomizeStart = true
        result.seed = 0
      }
      return result
    }

    func differsFromPublication(_ value: Settings) -> Bool {
      normalized(value) != normalized(published ?? .appDefaults)
    }

    func needsConfirmation(_ value: Settings) -> Bool {
      normalized(value) != normalized(initial) && (published == nil || differsFromPublication(value))
    }
  }

  func publish(_ settings: Settings) throws {
    guard let url else { throw CocoaError(.fileNoSuchFile) }
    let snapshot = Configuration(revision: UUID(), settings: settings.forStorage)
    let data = try JSONEncoder().encode(snapshot)
    guard data.count <= Self.maxBytes else { throw CocoaError(.fileReadTooLarge) }
    try FileManager.default.createDirectory(
      at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try data.write(to: url, options: .atomic)
    guard self.snapshot() == snapshot else { throw CocoaError(.fileReadCorruptFile) }
  }

  private func snapshot() -> Configuration? {
    guard let url else { return nil }
    let fd = open(url.path, O_RDONLY | O_CLOEXEC | O_NOFOLLOW | O_NONBLOCK)
    guard fd >= 0 else { return nil }
    let file = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
    defer { try? file.close() }
    var info = stat()
    guard fstat(fd, &info) == 0, info.st_mode & S_IFMT == S_IFREG,
      info.st_size <= Self.maxBytes,
      let data = try? file.read(upToCount: Self.maxBytes + 1), data.count <= Self.maxBytes,
      let applied = try? JSONDecoder().decode(Configuration.self, from: data),
      applied.revision != nil else { return nil }
    return applied
  }

  func load(_ defaults: UserDefaults) -> Configuration {
    func stored(_ key: String) -> Configuration? {
      guard let data = defaults.data(forKey: key), data.count <= Self.maxBytes else { return nil }
      return try? JSONDecoder().decode(Configuration.self, from: data)
    }

    // A transient read failure on a new view must not revive native settings
    // from before the last Apply. Keep this fallback separate from Options.
    let backup = stored(Self.lastApplyKey)
    let applied = snapshot() ?? backup
    if let applied, applied.revision != backup?.revision,
      let data = try? JSONEncoder().encode(applied) {
      defaults.set(data, forKey: Self.lastApplyKey)
    }
    let local = stored(Self.optionsKey)
    if var applied, applied.revision != local?.revision {
      applied.settings = applied.settings.forStorage
      return applied
    }
    // On upgrade, a native edit may be the only remaining record of an
    // earlier Apply. Keep its revision so a missing file cannot enable writes.
    return Configuration(
      revision: applied?.revision ?? local?.revision,
      settings: local?.settings.forStorage ?? Settings.load(defaults))
  }

  // Two native edits can share the same Apply revision. Compare the saved
  // settings, never the randomized seed or playback state of a running scene.
  func update(after previous: Configuration, in defaults: UserDefaults) -> Configuration? {
    let latest = load(defaults)
    if previous.revision != nil && latest.revision == nil { return nil }
    return latest == previous ? nil : latest
  }

  // Playback may use a backup. A write must be based on a fresh Apply, or
  // a confirmed absent file for users who have only used native Options.
  private func currentRevisionMatches(_ revision: UUID?) -> Bool {
    if let revision { return snapshot()?.revision == revision }
    guard let url else { return false }
    var info = stat()
    return lstat(url.path, &info) != 0 && errno == ENOENT
  }

  func canShare(_ configuration: Configuration, in defaults: UserDefaults) -> Bool {
    currentRevisionMatches(configuration.revision) && load(defaults) == configuration
  }

  func saveOptions(
    _ settings: Settings, basedOn previous: Configuration, in defaults: UserDefaults
  ) -> Bool {
    let next = Configuration(revision: previous.revision, settings: settings.forStorage)
    guard load(defaults) == previous, currentRevisionMatches(previous.revision),
      let data = try? JSONEncoder().encode(next),
      data.count <= Self.maxBytes else { return false }
    defaults.set(data, forKey: Self.optionsKey)
    return defaults.synchronize() && load(defaults) == next && currentRevisionMatches(next.revision)
  }
}
