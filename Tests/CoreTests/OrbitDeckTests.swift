import XCTest

@testable import ThreeBodyCore

final class OrbitDeckTests: XCTestCase {
  private var settings: Settings {
    var s = Settings()
    s.scenes = .choreography
    return s
  }

  private func finishFade(_ scene: Scene) {
    for _ in 0..<12 { scene.advance(seconds: 0.25) }
  }

  func testAppDefaultsRespectSavedPreferences() throws {
    let suite = "ThreeBodyTest-" + UUID().uuidString
    let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    let fresh = Settings.load(defaults)
    XCTAssertEqual(fresh.mode, .cinematic)
    XCTAssertEqual(fresh.scenes, .choreography)
    XCTAssertTrue(Scene.launch(settings: fresh).orbit != nil)
    var saved = fresh
    saved.mode = .fabric
    saved.scenes = .auto
    saved.save(defaults)
    XCTAssertEqual(Settings.load(defaults), saved)
    defaults.set(Data("{}".utf8), forKey: "configuration")
    XCTAssertEqual(Settings.load(defaults), fresh)
  }

  func testPaletteAndZoomFollowTheActiveEpisode() throws {
    let scene = Scene(settings: settings, seed: 42)
    let palette = scene.paletteSeed
    let base = scene.viewScale(aspect: 1.6)
    for _ in 0..<60 { scene.advance(seconds: 0.25) }
    XCTAssertEqual(scene.viewScale(aspect: 1.6), base * 1.02, accuracy: 1e-10)
    for _ in 0..<120 { scene.advance(seconds: 0.25) }
    XCTAssertEqual(scene.viewScale(aspect: 1.6), base * 0.98, accuracy: 1e-10)
    scene.restart()
    XCTAssertEqual(scene.viewScale(aspect: 1.6), base)
    XCTAssertEqual(scene.paletteSeed, palette)
    var changed = settings
    changed.seed = 77
    scene.apply(changed)
    scene.advance(seconds: 0.25)
    XCTAssertEqual(scene.paletteSeed, palette)
    finishFade(scene)
    XCTAssertNotEqual(scene.paletteSeed, palette)
    XCTAssertEqual(Scene.launch(settings: scene.replaySettings).paletteSeed, scene.paletteSeed)
    let live = Scene()
    XCTAssertEqual(live.viewScale(aspect: 1.6), live.cameraScale)
  }

  func testAllOrbitsAndFraming() {
    XCTAssertEqual(Orbit.catalog.count, 50)
    XCTAssertEqual(Set(Orbit.ids).count, 50)
    XCTAssertEqual(Set(Orbit.catalog.map { $0.entry.source }).count, 50)
    for orbit in Orbit.catalog {
      let n = Orbit.count
      for j in 0..<n {
        let p = orbit.positions(at: (Double(j) + 0.5) * orbit.period / Double(n))
        XCTAssertLessThan((p[0] + p[1] + p[2]).length, 1e-6, orbit.entry.id)
        XCTAssertGreaterThan((p[0] - p[1]).length, 0.04)
        for aspect in [0.5625, 1.6, 2.33] {
          for mode in VisualMode.allCases {
            let scale = orbit.scale(aspect: aspect, mode: mode)
            let z = p[0].y + 0.035
            let factor = 1.48 / scale / (1 - z * 0.06 - 0.42 * 0.03)
            let x = (abs(p[0].x) + 0.055) * factor / aspect
            let y = (abs(p[0].y) + 0.035) * factor * (mode == .fabric ? 0.74 : 0.98)
              + (mode == .fabric ? 0.08 : 0.03)
            XCTAssertLessThan(max(x, y), 0.86, orbit.entry.id)
            // Conservative bound at the closest point of the zoom cycle.
            XCTAssertLessThan(max(x, y) / 0.98, 0.87, orbit.entry.id)
          }
        }
      }
    }
  }

  func testRandomRoundsAndRestart() throws {
    let scene = Scene(settings: settings, seed: 42)
    var last: String?
    for _ in 0..<3 {
      var seen = Set<String>()
      for _ in 0..<50 {
        let id = try XCTUnwrap(scene.orbit?.entry.id)
        XCTAssertNotEqual(last, id)
        XCTAssertTrue(seen.insert(id).inserted)
        let start = scene.positions
        scene.advance(seconds: 0.25)
        scene.restart()
        XCTAssertEqual(scene.positions, start)
        XCTAssertTrue(scene.guideSegments.isEmpty)
        last = id
        scene.next()
        finishFade(scene)
      }
      XCTAssertEqual(seen, Set(Orbit.ids))
    }
  }

  func testReplayRestoresOrderAndPhaseThroughRefill() throws {
    let scene = Scene(settings: settings, seed: 77)
    for _ in 0..<32 {
      scene.next()
      finishFade(scene)
    }
    let json = try JSONEncoder().encode(scene.replaySettings)
    let replay = Scene.launch(settings: try JSONDecoder().decode(Settings.self, from: json))
    for _ in 0..<60 {
      XCTAssertEqual(scene.title, replay.title)
      XCTAssertEqual(scene.positions, replay.positions)
      XCTAssertEqual(scene.paletteSeed, replay.paletteSeed)
      scene.next()
      replay.next()
      finishFade(scene)
      finishFade(replay)
    }
  }

  func testRandomStartsShareHistoryButFixedSeedsAreIndependent() throws {
    let suite = "ThreeBodyTest-" + UUID().uuidString
    let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    var fixed = settings
    fixed.randomizeStart = false
    let expected = Scene.launch(settings: fixed).title
    var seen = Set<String>()
    for seed in 1...50 {
      let scene = Scene.launch(settings: settings, randomSeed: UInt64(seed), history: defaults)
      XCTAssertTrue(seen.insert(scene.title).inserted)
      XCTAssertEqual(Scene.launch(settings: fixed, history: defaults).title, expected)
    }
    XCTAssertEqual(seen.count, 50)
  }

  func testRandomPreferencesDoNotPinExplicitOrbit() throws {
    let suite = "ThreeBodyTest-" + UUID().uuidString
    let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    var chosen = settings
    chosen.orbitReplay = OrbitDeck(startingWith: "dragonfly")
    chosen.save(defaults)
    XCTAssertNil(Settings.load(defaults).orbitReplay)
    chosen.randomizeStart = false
    chosen.save(defaults)
    XCTAssertEqual(Settings.load(defaults).orbitReplay, chosen.orbitReplay)
  }

  func testExportDuringFadeDoesNotConsumeNextOrbit() throws {
    let suite = "ThreeBodyTest-" + UUID().uuidString
    let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    let scene = Scene(history: defaults)
    scene.apply(settings)
    let replay = Scene.launch(settings: scene.replaySettings)
    XCTAssertEqual(scene.replaySettings.orbitReplay, replay.replaySettings.orbitReplay)
    finishFade(scene)
    XCTAssertEqual(replay.positions, scene.positions)
    XCTAssertEqual(scene.replaySettings.orbitReplay?.remaining.count, 49)
  }

  func testTwoDisplaysShareRoundsWithoutRepeatingAtTheBoundary() throws {
    let suite = "ThreeBodyTest-" + UUID().uuidString
    let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    let a = Scene.launch(settings: settings, randomSeed: 42, history: defaults)
    let b = Scene.launch(settings: settings, randomSeed: 21, history: defaults)
    for _ in 0..<3 {
      var seen = Set<String>()
      for _ in 0..<25 {
        for scene in [a, b] {
          XCTAssertTrue(seen.insert(scene.title).inserted)
          let old = scene.title
          scene.next()
          finishFade(scene)
          XCTAssertNotEqual(scene.title, old)
        }
      }
    }
  }

  func testAutomaticChangeAfterTwoPeriods() throws {
    var s = settings
    s.orbitReplay = OrbitDeck(startingWith: "infinity")
    s.speed = 2
    let scene = Scene(settings: s)
    let orbit = try XCTUnwrap(scene.orbit)
    let steps = Int(2 * orbit.period / (Scene.unitsPerSecond * s.speed * 0.25))
    for _ in 0..<steps { scene.advance(seconds: 0.25) }
    XCTAssertFalse(scene.isTransitioning)
    scene.advance(seconds: 0.25)
    XCTAssertTrue(scene.isTransitioning)
    finishFade(scene)
    XCTAssertNotEqual(scene.title, orbit.entry.title)
    XCTAssertTrue(scene.guideSegments.isEmpty)
    XCTAssertEqual(scene.trails.count, 1)
  }
}
