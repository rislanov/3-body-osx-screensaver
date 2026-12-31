import XCTest

@testable import ThreeBodyCore

final class SaverSettingsTests: XCTestCase {
  func testInstallationGuidanceForPreviewAndDuplicateCopies() {
    typealias Installation = SaverSettings.Installation
    XCTAssertEqual(Installation(builds: []), .missing)
    XCTAssertEqual(Installation(builds: [26]), .outdated)
    XCTAssertEqual(Installation(builds: [26, 25]), .outdated)
    XCTAssertEqual(Installation(builds: [26, 28]), .mixed)
    XCTAssertEqual(Installation(builds: [28, 26]), .mixed)
    XCTAssertEqual(Installation(builds: [27]), .ready)
    XCTAssertEqual(Installation(builds: [28, 28]), .ready)
  }

  func testDraftWarnsOnlyForNewUnappliedEdits() {
    var kept = Settings.appDefaults
    kept.scenes = .eight
    let draft = SaverSettings.Draft(initial: kept, published: .appDefaults)
    XCTAssertTrue(draft.differsFromPublication(kept))
    XCTAssertFalse(draft.needsConfirmation(kept))
    XCTAssertFalse(draft.needsConfirmation(.appDefaults))
    kept.glow = 1.2
    XCTAssertTrue(draft.needsConfirmation(kept))
    let first = SaverSettings.Draft(initial: kept, published: nil)
    XCTAssertTrue(first.needsConfirmation(.appDefaults))
  }

  func testDraftIgnoresOnlyRandomSeeds() {
    var original = Settings.appDefaults
    var next = original
    next.seed = 125
    next.randomizeStart = nil
    let draft = SaverSettings.Draft(initial: original, published: original)
    XCTAssertFalse(draft.differsFromPublication(next))
    XCTAssertFalse(draft.needsConfirmation(next))
    next.randomizeStart = false
    XCTAssertTrue(draft.needsConfirmation(next))
    original.randomizeStart = false
    XCTAssertTrue(SaverSettings.Draft(initial: original, published: original).needsConfirmation(next))
  }

  func testFailedApplyDoesNotChangePublishedSettings() throws {
    try withStore { store, _, _ in
      try store.publish(.appDefaults)
      var bad = Settings()
      bad.presetID = String(repeating: "a", count: 70_000)
      XCTAssertThrowsError(try store.publish(bad))
      XCTAssertEqual(store.lastPublished, .appDefaults)
    }
  }

  private func withStore(_ test: (SaverSettings, URL, UserDefaults) throws -> Void) throws {
    let id = "ThreeBodyTest-" + UUID().uuidString
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(id)
    let url = directory.appendingPathComponent("applied-v1.json")
    let defaults = try XCTUnwrap(UserDefaults(suiteName: id))
    defer {
      defaults.removePersistentDomain(forName: id)
      try? FileManager.default.removeItem(at: directory)
    }
    try test(SaverSettings(url: url), url, defaults)
  }

  func testApplyAndNativeOptionsPrecedence() throws {
    try withStore { store, url, defaults in
      XCTAssertEqual(store.load(defaults).settings, .appDefaults)
      var native = Settings()
      native.scenes = .eight
      native.save(defaults)
      XCTAssertEqual(store.load(defaults).settings, native)
      XCTAssertFalse(FileManager.default.fileExists(atPath: url.path))
      let before = store.load(defaults)
      XCTAssertTrue(store.saveOptions(native, basedOn: before, in: defaults))

      var draft = Settings.appDefaults
      draft.scenes = .newYear
      try store.publish(draft)
      let first = store.load(defaults)
      XCTAssertNotNil(first.revision)
      XCTAssertEqual(first.settings, draft)
      XCTAssertFalse(store.saveOptions(native, basedOn: before, in: defaults))
      XCTAssertTrue(store.saveOptions(native, basedOn: first, in: defaults))
      XCTAssertEqual(store.load(defaults).settings, native)

      try store.publish(draft)
      XCTAssertNotEqual(store.load(defaults).revision, first.revision)
      XCTAssertFalse(store.saveOptions(native, basedOn: first, in: defaults))
      XCTAssertEqual(store.load(defaults).settings, draft)
    }
  }

  func testRetainedViewPicksUpApplyOverLegacyNewYearOnlyOnce() throws {
    try withStore { store, url, defaults in
      var legacy = Settings.appDefaults
      legacy.scenes = .newYear
      legacy.save(defaults)
      let initial = store.load(defaults)
      XCTAssertEqual(initial.settings.speed, 2)
      XCTAssertEqual(initial.settings.scenes, .newYear)
      XCTAssertNil(store.update(after: initial, in: defaults))

      var next = Settings.appDefaults
      next.scenes = .eight
      next.speed = 1
      try store.publish(next)
      let change = try XCTUnwrap(store.update(after: initial, in: defaults))
      XCTAssertEqual(change.settings, next)
      XCTAssertNil(store.update(after: change, in: defaults))
      XCTAssertTrue(store.saveOptions(legacy, basedOn: change, in: defaults))
      let native = try XCTUnwrap(store.update(after: change, in: defaults))
      XCTAssertEqual(native.settings, legacy)
      XCTAssertEqual(native.revision, change.revision)
      XCTAssertFalse(store.saveOptions(next, basedOn: change, in: defaults))
      XCTAssertNil(store.update(after: native, in: defaults))
      try store.publish(next)
      let reapplied = try XCTUnwrap(store.update(after: native, in: defaults))
      XCTAssertEqual(reapplied.settings, next)
      try Data("{}".utf8).write(to: url)
      XCTAssertNil(store.update(after: reapplied, in: defaults))
      XCTAssertEqual(store.load(defaults), reapplied)
      try FileManager.default.removeItem(at: url)
      XCTAssertEqual(store.load(defaults), reapplied)
      try store.publish(legacy)
      XCTAssertEqual(store.update(after: reapplied, in: defaults)?.settings, legacy)
    }
  }

  func testNativeEditsBeforeFirstApplyRefreshOtherViews() throws {
    try withStore { store, _, defaults in
      let initial = store.load(defaults)
      var tree = initial.settings
      tree.scenes = .newYear
      XCTAssertTrue(store.saveOptions(tree, basedOn: initial, in: defaults))
      let other = try XCTUnwrap(store.update(after: initial, in: defaults))
      XCTAssertNil(other.revision)
      XCTAssertEqual(other.settings, tree)
      XCTAssertFalse(store.saveOptions(initial.settings, basedOn: initial, in: defaults))
      XCTAssertEqual(store.load(defaults), other)
    }
  }

  func testUnreadableApplyIsOnlyAFallbackForRendering() throws {
    try withStore { store, url, defaults in
      try store.publish(.appDefaults)
      let previous = store.load(defaults)
      var newer = Settings.appDefaults
      newer.scenes = .eight
      try store.publish(newer)
      let latest = try Data(contentsOf: url)
      try Data("{}".utf8).write(to: url, options: .atomic)
      XCTAssertEqual(store.load(defaults), previous)
      XCTAssertFalse(store.saveOptions(Settings(), basedOn: previous, in: defaults))
      XCTAssertEqual(store.load(defaults), previous)
      try FileManager.default.removeItem(at: url)
      XCTAssertFalse(store.saveOptions(Settings(), basedOn: previous, in: defaults))
      try latest.write(to: url, options: .atomic)
      XCTAssertFalse(store.saveOptions(Settings(), basedOn: previous, in: defaults))
      XCTAssertEqual(store.load(defaults).settings, newer)
    }
  }

  func testUpgradeKeepsNativeRevisionWhenApplyFileIsMissing() throws {
    try withStore { store, _, defaults in
      // 0.5.1 persisted the native edit but had no lastReadableApply cache.
      let native = SaverSettings.Configuration(revision: UUID(), settings: Settings())
      defaults.set(try JSONEncoder().encode(native), forKey: "saverOptions")
      let restored = store.load(defaults)
      XCTAssertEqual(restored, native)
      XCTAssertFalse(store.saveOptions(.appDefaults, basedOn: restored, in: defaults))
      XCTAssertEqual(store.load(defaults), native)
      try store.publish(.appDefaults)
      XCTAssertEqual(store.load(defaults).settings, .appDefaults)
    }
  }

  func testApplyPreservesFixedReplayButDoesNotPinRandomOrbit() throws {
    try withStore { store, _, defaults in
      var draft = Settings.appDefaults
      draft.seed = UInt64.max
      draft.orbitReplay = try XCTUnwrap(OrbitDeck(startingWith: "dragonfly"))
      draft.randomizeStart = false
      try store.publish(draft)
      XCTAssertEqual(store.load(defaults).settings, draft)
      draft.randomizeStart = true
      draft.glow = 100
      try store.publish(draft)
      let saved = store.load(defaults).settings
      XCTAssertNil(saved.orbitReplay)
      XCTAssertEqual(saved.glow, 2)
      XCTAssertNil(defaults.data(forKey: "choreography.deck.v2"))
    }
  }

  func testMissingOrBadSnapshotKeepsNativeOptions() throws {
    try withStore { store, url, defaults in
      let native = Settings()
      try store.publish(.appDefaults)
      XCTAssertTrue(store.saveOptions(native, basedOn: store.load(defaults), in: defaults))
      for data in [Data("{}".utf8), Data("bad".utf8), Data(repeating: 32, count: 70_000)] {
        try data.write(to: url)
        XCTAssertEqual(store.load(defaults).settings, native)
      }
      try FileManager.default.removeItem(at: url)
      XCTAssertEqual(store.load(defaults).settings, native)
      try FileManager.default.createDirectory(at: url, withIntermediateDirectories: false)
      XCTAssertThrowsError(try store.publish(.appDefaults))
      XCTAssertEqual(store.load(defaults).settings, native)
    }
  }
}
