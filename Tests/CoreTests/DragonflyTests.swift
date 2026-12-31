import XCTest

@testable import ThreeBodyCore

final class DragonflyTests: XCTestCase {
  private func settings(speed: Double = 1, trail: Double = 18) -> Settings {
    var s = Settings()
    s.scenes = .choreography
    s.orbitReplay = OrbitDeck(startingWith: "dragonfly")
    s.speed = speed
    s.trailSeconds = trail
    return s
  }

  func testOrbitIdentityAndSeam() throws {
    let orbit = try XCTUnwrap(Orbit.load(id: "dragonfly"))
    XCTAssertNil(Orbit(entry: orbit.entry, data: Data(count: Orbit.count * 8)))
    XCTAssertNil(Orbit(entry: orbit.entry, data: Data()))
    let period = orbit.period
    let start = orbit.positions(at: 0)
    XCTAssertEqual(start[0].length, 0.0562066094, accuracy: 1e-7)
    XCTAssertEqual(start[1].length, 1.998961058, accuracy: 1e-6)
    var closest = Double.infinity
    for j in 0..<(Orbit.count * 4) {
      let t = Double(j) * period / Double(Orbit.count * 4)
      let p = orbit.positions(at: t)
      closest = min(closest, (p[0] - p[1]).length)
      XCTAssertLessThan((p[0] + p[1] + p[2]).length, 1e-6)
    }
    XCTAssertEqual(closest, 0.05231, accuracy: 0.00052)
    for t in [-0.005, 0, 0.001, 17.8, period - 0.001] {
      let p = orbit.positions(at: t)
      let shifted = orbit.positions(at: t + period / 3)
      let wrapped = orbit.positions(at: t + period)
      for i in 0..<3 {
        XCTAssertLessThan((shifted[i] - p[(i + 1) % 3]).length, 1e-10)
        XCTAssertLessThan((wrapped[i] - p[i]).length, 1e-10)
      }
    }
  }

  func testGuideGrowsFromEachStartingPositionAcrossTheSeam() {
    let scene = Scene(settings: settings(), seed: 42)
    let start = scene.simulationTime
    XCTAssertTrue(scene.guideSegments.isEmpty)
    XCTAssertEqual(scene.trails.samples.map(\.time), [start])

    // At this seed one star crosses the end of the shared point buffer.
    for _ in 0..<1200 { scene.advance(seconds: 1 / 30) }
    let n = Orbit.count
    let drawn = scene.guideSegments.flatMap { $0 }
    XCTAssertEqual(scene.guideSegments.count, 4)
    XCTAssertEqual(Set(drawn).count, drawn.count)
    let spacing = scene.orbit!.period / Double(n)
    let first = Int(ceil(start / spacing))
    let last = Int(floor(scene.simulationTime / spacing))
    let expected = (0..<3).flatMap { body in
      (first..<last).map { ($0 + body * (n / 3)) % n }
    }
    XCTAssertEqual(drawn, expected)
    scene.settings.speed = 2
    for _ in 0..<720 { scene.advance(seconds: 1 / 30) }
    XCTAssertEqual(scene.guideSegments, [0..<n])
    scene.restart()
    XCTAssertTrue(scene.guideSegments.isEmpty)
    XCTAssertEqual(scene.trails.samples.map(\.time), [start])
  }

  func testUninterruptedPlaybackAndTrails() {
    for (speed, trail) in [(0.5, 8.0), (1.0, 18.0), (2.0, 25.0)] {
      let s = settings(speed: speed, trail: trail)
      let a = Scene(settings: s)
      let b = Scene(settings: s)
      let start = a.positions
      let generation = a.generation
      let duration = a.orbit!.period / (speed * Scene.unitsPerSecond)
      for (scene, fps) in [(a, 30), (b, 60)] {
        let count = Int(duration * Double(fps))
        for _ in 0..<count { scene.advance(seconds: 1 / Double(fps)) }
        XCTAssertFalse(scene.isTransitioning)
        scene.advance(seconds: duration - Double(count) / Double(fps))
        XCTAssertEqual(scene.guideSegments, [0..<Orbit.count])
        XCTAssertEqual(scene.generation, generation)
        XCTAssertEqual(scene.opacity, 1)
        XCTAssertEqual(scene.trails.count, Int(trail * 36))
        let before = scene.positions
        scene.advance(seconds: 5)
        XCTAssertEqual(scene.positions, before)
        for i in 0..<3 {
          XCTAssertLessThan((before[i] - start[i]).length, 1e-8)
        }
        // Accumulated floating point error may put the final sample just below T.
        scene.advance(seconds: 1e-7)
        XCTAssertTrue(scene.isTransitioning)
      }
      XCTAssertEqual(a.trails.samples.map(\.time), b.trails.samples.map(\.time))
    }
  }

  func testImportRestoresOriginalPhaseAfterNext() throws {
    let scene = Scene(settings: settings(), seed: 42)
    let original = scene.positions
    let data = try JSONEncoder().encode(scene.replaySettings)
    scene.next()
    for _ in 0..<12 { scene.advance(seconds: 0.25) }
    XCTAssertNotEqual(scene.positions, original)
    let saved = try JSONDecoder().decode(Settings.self, from: data)
    scene.apply(saved, importing: true)
    for _ in 0..<12 { scene.advance(seconds: 0.25) }
    XCTAssertEqual(scene.positions, original)
  }

  func testInvalidPlaybackSettingsAreSanitized() {
    let scene = Scene()
    scene.apply(settings(speed: .infinity, trail: .infinity))
    XCTAssertEqual(scene.settings.speed, 1)
    XCTAssertEqual(scene.settings.trailSeconds, 18)
    scene.settings.speed = .nan
    XCTAssertEqual(scene.settings.speed, 1)
  }

  func testLatestPresetWinsDuringEitherHalfOfFade() {
    for ticks in [3, 9] {
      let scene = Scene(settings: settings())
      var live = Settings()
      live.presetID = "ribbon"
      scene.apply(live)
      for _ in 0..<ticks { scene.advance(seconds: 0.25) }
      live.scenes = .chaotic
      live.presetID = "binary"
      scene.apply(live)
      for _ in 0..<12 { scene.advance(seconds: 0.25) }
      XCTAssertFalse(scene.isTransitioning)
      XCTAssertNil(scene.orbit)
      XCTAssertEqual(scene.replaySettings.presetID, "binary")
    }
  }

  func testReplayAndModeChanges() throws {
    let s = Scene.launch(settings: settings(), randomSeed: 123)
    XCTAssertEqual(s.title, "Dragonfly")
    let start = s.positions
    s.advance(seconds: 0.2)
    s.restart()
    XCTAssertEqual(s.positions, start)
    s.next()
    for _ in 0..<12 { s.advance(seconds: 0.25) }
    XCTAssertNotEqual(s.positions, start)
    let data = try JSONEncoder().encode(s.replaySettings)
    let replay = try JSONDecoder().decode(Settings.self, from: data)
    XCTAssertNil(replay.presetID)
    XCTAssertEqual(Scene.launch(settings: replay).positions, s.positions)
    var live = Settings()
    live.scenes = .eight
    s.apply(live)
    for _ in 0..<8 { s.advance(seconds: 0.25) }
    XCTAssertNil(s.orbit)
    s.apply(settings())
    for _ in 0..<12 { s.advance(seconds: 0.25) }
    XCTAssertEqual(s.title, "Dragonfly")
    s.apply(live)
    for _ in 0..<12 { s.advance(seconds: 0.25) }
    XCTAssertEqual(s.title, "Figure Eight")
    XCTAssertEqual(s.physics.bodies, Scene(settings: live).physics.bodies)
  }
}
