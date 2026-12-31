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
    XCTAssertEqual(fresh.speed, 2)
    XCTAssertTrue(Scene.launch(settings: fresh).orbit != nil)
    var saved = fresh
    saved.speed = 1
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

  func testSkippedDrawsDoNotOverwriteHistoryOnFailure() throws {
    let suite = "ThreeBodyTest-" + UUID().uuidString
    let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    var tried = [String]()
    let first = try XCTUnwrap(OrbitDeck.draw(after: nil, random: 42, history: defaults) { id in
      tried.append(id)
      return tried.count == 2
    })
    XCTAssertEqual(first.current, tried[1])
    XCTAssertFalse(first.remaining.contains(tried[0]))
    let expected = OrbitDeck.draw(after: nil, random: 42, history: defaults, commit: false)
    var attempts = 0
    let failed = OrbitDeck.draw(after: nil, random: 42, history: defaults) { _ in
      attempts += 1
      return false
    }
    XCTAssertNil(failed)
    XCTAssertEqual(attempts, first.remaining.count + Orbit.ids.count)
    XCTAssertEqual(OrbitDeck.draw(after: nil, random: 42, history: defaults), expected)
  }

  func testAllOrbitsAndFraming() throws {
    XCTAssertNil(Orbit.load(id: "unknown"))
    XCTAssertEqual(Orbit.ids.count, 150)
    XCTAssertEqual(Set(Orbit.ids).count, 150)
    var sources = Set<String>(), digests = Set<String>()
    XCTAssertTrue(Set(Orbit.ids).isDisjoint(with: Preset.catalog.map { $0.id }))
    for id in Orbit.ids {
      let orbit = try XCTUnwrap(Orbit.load(id: id))
      XCTAssertEqual(orbit.entry.id, id)
      XCTAssertTrue(sources.insert(orbit.entry.source).inserted)
      XCTAssertTrue(digests.insert(orbit.entry.digest).inserted)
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

  func testUpgradeAddsNewOrbitsOnceWithoutReplayingSeenOnes() throws {
    let suite = "ThreeBodyTest-" + UUID().uuidString
    let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    let data = Data(#"{"current":"dragonfly","remaining":["infinity"]}"#.utf8)
    defaults.set(data, forKey: "choreography.deck.v1")
    let original = """
      dragonfly infinity heart ram comet clover star-knot lantern hourglass lyre
      quatrefoil crown lion lotus whirlpool chalice moth trinity starfish shuttle rabbit
      iris compass bow-tie scissors mask trillium orchid trefoil spindle eclipse wild-rose
      tumble arrow heron pendant cathedral water-lily gale seven-sisters harp lens canopy
      dahlia spiral silk heartwood halo firefly monarch
      """.split(whereSeparator: { $0.isWhitespace }).map(String.init)
    XCTAssertEqual(Array(Orbit.ids.prefix(50)), original)
    let pending = Set(Orbit.ids).subtracting(original).union(["infinity"])
    let preview = OrbitDeck.draw(after: nil, random: 42, history: defaults, commit: false)
    XCTAssertNil(defaults.data(forKey: "choreography.deck.v2"))
    var seen = Set<String>()
    for _ in pending {
      let draw = try XCTUnwrap(OrbitDeck.draw(after: nil, random: 42, history: defaults))
      if seen.isEmpty { XCTAssertEqual(draw, preview) }
      XCTAssertTrue(seen.insert(draw.current).inserted)
    }
    XCTAssertEqual(seen, pending)
  }

  func testRandomRoundsAndRestart() throws {
    let scene = Scene(settings: settings, seed: 42)
    var last: String?
    for _ in 0..<3 {
      var seen = Set<String>()
      for _ in 0..<Orbit.ids.count {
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
    for _ in 0..<Orbit.ids.count {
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
    for seed in 1...Orbit.ids.count {
      let scene = Scene.launch(settings: settings, randomSeed: UInt64(seed), history: defaults)
      XCTAssertTrue(seen.insert(scene.title).inserted)
      XCTAssertEqual(Scene.launch(settings: fixed, history: defaults).title, expected)
    }
    XCTAssertEqual(seen.count, 150)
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
    XCTAssertEqual(scene.replaySettings.orbitReplay?.remaining.count, Orbit.ids.count - 1)
  }

  func testTwoDisplaysShareRoundsWithoutRepeatingAtTheBoundary() throws {
    let suite = "ThreeBodyTest-" + UUID().uuidString
    let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    let a = Scene.launch(settings: settings, randomSeed: 42, history: defaults)
    let b = Scene.launch(settings: settings, randomSeed: 21, history: defaults)
    for _ in 0..<3 {
      var seen = Set<String>()
      for _ in 0..<(Orbit.ids.count / 2) {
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

  func testAutomaticRoundCoversEveryOrbit() throws {
    let scene = Scene(settings: .appDefaults, seed: 42)
    var seen = Set<String>()
    for _ in Orbit.ids {
      let orbit = try XCTUnwrap(scene.orbit)
      XCTAssertTrue(seen.insert(orbit.entry.id).inserted)
      let ticks = Int(ceil(orbit.period / (Scene.unitsPerSecond * scene.settings.speed * 0.25)))
      for _ in 0..<(ticks - 1) { scene.advance(seconds: 0.25) }
      XCTAssertFalse(scene.isTransitioning)
      XCTAssertEqual(scene.guideSegments, [0..<Orbit.count])
      scene.advance(seconds: 0.25)
      XCTAssertTrue(scene.isTransitioning)
      finishFade(scene)
      XCTAssertFalse(scene.isTransitioning)
    }
    XCTAssertEqual(seen, Set(Orbit.ids))
  }

  func testAutomaticChangeAfterOnePeriod() throws {
    var s = settings
    s.orbitReplay = OrbitDeck(startingWith: "infinity")
    s.speed = 2
    let scene = Scene(settings: s)
    let orbit = try XCTUnwrap(scene.orbit)
    let steps = Int(orbit.period / (Scene.unitsPerSecond * s.speed * 0.25))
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
