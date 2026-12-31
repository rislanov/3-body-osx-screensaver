import Foundation

public enum VisualMode: String, Codable, CaseIterable, Sendable {
  case fabric = "Gravity Fabric"
  case cinematic = "Cinematic"
}
public enum SceneMode: String, Codable, CaseIterable, Sendable {
  case auto = "Auto"
  case chaotic = "Chaotic"
  case eight = "Figure Eight"
  case choreography = "Choreography"
  case newYear = "New Year"
}
public enum Quality: String, Codable, CaseIterable, Sendable {
  case auto = "Auto"
  case high = "High"
  case low = "Low"
}
public struct Settings: Codable, Equatable, Sendable {
  public var mode: VisualMode = .fabric
  public var scenes: SceneMode = .auto
  public var speed = 1.0
  public var trailSeconds = 18.0
  public var glow = 1.0
  public var grid = 0.7
  public var quality: Quality = .auto
  // nil in older configuration files means the new random-start default.
  public var randomizeStart: Bool? = true
  public var seed: UInt64 = 42
  public var presetID: String? = nil
  var orbitReplay: OrbitDeck?
  public init() {}

  // Keep the core's live simulation defaults independent of the app's first run.
  static var appDefaults: Settings {
    var settings = Settings()
    settings.mode = .cinematic
    settings.scenes = .choreography
    settings.speed = 2
    return settings
  }

  public mutating func sanitize() {
    if ![0.5, 1, 2].contains(speed) { speed = 1 }
    trailSeconds = trailSeconds.isFinite ? min(25, max(8, trailSeconds)) : 18
    glow = glow.isFinite ? min(2, max(0.2, glow)) : 1
    grid = grid.isFinite ? min(1.5, max(0, grid)) : 0.7
  }
  public static func load(_ defaults: UserDefaults) -> Settings {
    guard let data = defaults.data(forKey: "configuration"),
      var s = try? JSONDecoder().decode(Self.self, from: data)
    else { return .appDefaults }
    s.sanitize()
    return s
  }
  var forStorage: Settings {
    // A one-off --preset should not pin a randomized launch to that orbit.
    var saved = self
    saved.sanitize()
    if saved.randomizeStart != false { saved.orbitReplay = nil }
    return saved
  }
  public func save(_ defaults: UserDefaults) {
    if let d = try? JSONEncoder().encode(forStorage) { defaults.set(d, forKey: "configuration") }
  }
}
