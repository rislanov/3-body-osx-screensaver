import XCTest

@testable import ThreeBodyCore

final class NewYearTests: XCTestCase {
  private var settings: Settings {
    var value = Settings.appDefaults
    value.scenes = .newYear
    return value
  }

  func testReferenceFrameAndClosedTracks() throws {
    let orbit = try XCTUnwrap(NewYearOrbit.shared)
    let start = orbit.positions(at: 0)
    let tips = [V2(273.47, 907.06), V2(539.99, 322.41), V2(806.54, 907.07)]
    for i in 0..<3 { XCTAssertLessThan((start[i] - tips[i]).length, 0.01) }
    XCTAssertEqual(orbit.positions(at: NewYearOrbit.period), start)
    XCTAssertEqual(orbit.positions(at: NewYearOrbit.period / 2)[1].y, 27, accuracy: 0.01)
    let before = orbit.positions(at: NewYearOrbit.period - 0.00001)
    for i in 0..<3 { XCTAssertLessThan((start[i] - before[i]).length, 0.01) }
  }

  func testSpeedLoopAndRestart() throws {
    let scene = Scene.launch(settings: settings)
    let start = scene.positions
    let generation = scene.generation
    let period = NewYearOrbit.period / (Scene.unitsPerSecond * settings.speed)
    for _ in 0..<300 { scene.advance(seconds: period / 600) }
    XCTAssertEqual(scene.positions[1].y, 27, accuracy: 0.01)
    for _ in 0..<300 { scene.advance(seconds: period / 600) }
    XCTAssertEqual(scene.generation, generation)
    XCTAssertFalse(scene.isTransitioning)
    for i in 0..<3 { XCTAssertLessThan((scene.positions[i] - start[i]).length, 0.001) }
    scene.advance(seconds: 0.2)
    XCTAssertNotEqual(scene.positions, start)
    scene.restart()
    XCTAssertEqual(scene.positions, start)
    XCTAssertEqual(scene.trails.count, 0)
  }

  func testSettingsAndFadeUseActiveSceneWithoutDrawingFromDeck() throws {
    let suite = "NewYearTests-" + UUID().uuidString
    let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    let scene = Scene.launch(settings: .appDefaults, history: defaults)
    let deck = try XCTUnwrap(defaults.data(forKey: "choreography.deck.v2"))
    settings.save(defaults)
    scene.apply(Settings.load(defaults))
    XCTAssertNotNil(scene.orbit)
    XCTAssertNil(scene.newYear)
    let replay = scene.replaySettings
    XCTAssertNil(replay.orbitReplay)
    XCTAssertNil(replay.presetID)
    for _ in 0..<12 { scene.advance(seconds: 0.25) }
    XCTAssertNotNil(scene.newYear)
    XCTAssertNil(scene.orbit)
    XCTAssertEqual(scene.title, "New Year")
    XCTAssertEqual(Scene.launch(settings: replay).positions, scene.positions)
    XCTAssertEqual(defaults.data(forKey: "choreography.deck.v2"), deck)
    scene.apply(.appDefaults)
    XCTAssertNotNil(scene.newYear)
    for _ in 0..<12 { scene.advance(seconds: 0.25) }
    XCTAssertNotNil(scene.orbit)
    XCTAssertNil(scene.newYear)
  }
}
