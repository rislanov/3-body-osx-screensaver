import XCTest
@testable import ThreeBodyCore

final class PreviewSettingsTests: XCTestCase {
  private func withDomains(_ test: (SaverSettings, UserDefaults, UserDefaults) throws -> Void) throws {
    let id = "ThreeBodyTest-" + UUID().uuidString
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent(id)
    let host = try XCTUnwrap(UserDefaults(suiteName: id))
    let app = try XCTUnwrap(UserDefaults(suiteName: id + "-preview"))
    defer {
      host.removePersistentDomain(forName: id)
      app.removePersistentDomain(forName: id + "-preview")
      try? FileManager.default.removeItem(at: dir)
    }
    try test(SaverSettings(url: dir.appendingPathComponent("applied.json")), host, app)
  }

  func testOptionsChangesReachIndependentPreviewUntilNextApply() throws {
    try withDomains { store, host, app in
      var native = Settings.appDefaults
      native.scenes = .newYear
      native.save(host)
      let legacy = try JSONEncoder().encode(store.load(host))
      XCTAssertEqual(store.preview(in: app, options: legacy).settings, native)
      try store.publish(.appDefaults)
      let applied = store.load(host)
      XCTAssertEqual(store.preview(in: app, options: legacy).settings, .appDefaults)
      native.quality = .low
      native.speed = 1
      XCTAssertTrue(store.saveOptions(native, basedOn: applied, in: host))
      let edit = try JSONEncoder().encode(store.load(host))
      let received = store.preview(in: app, options: edit)
      XCTAssertEqual(received.settings, native)
      XCTAssertEqual(received.effective, store.load(host))
      XCTAssertEqual(store.preview(in: app, options: nil), received)
      native.scenes = .eight
      XCTAssertTrue(store.saveOptions(native, basedOn: store.load(host), in: host))
      let next = try JSONEncoder().encode(store.load(host))
      XCTAssertEqual(store.preview(in: app, options: next).settings, native)
      XCTAssertEqual(store.lastPublished, .appDefaults)
      try store.publish(.appDefaults)
      XCTAssertEqual(store.preview(in: app, options: next).settings, .appDefaults)
    }
  }

  func testDraftSurvivesNativeEditsEvenWhenDraftEqualsApply() throws {
    try withDomains { store, host, app in
      try store.publish(.appDefaults)
      var native = Settings.appDefaults
      native.scenes = .newYear
      XCTAssertTrue(store.saveOptions(native, basedOn: store.load(host), in: host))
      let edit = try JSONEncoder().encode(store.load(host))
      store.saveDraft(.appDefaults, in: app, options: edit)
      native.quality = .low
      XCTAssertTrue(store.saveOptions(native, basedOn: store.load(host), in: host))
      let next = try JSONEncoder().encode(store.load(host))
      let kept = store.preview(in: app, options: next)
      XCTAssertEqual(kept.settings, .appDefaults)
      XCTAssertEqual(kept.effective?.settings, native)
      store.saveDraft(native, in: app, options: next)
      XCTAssertEqual(store.preview(in: app, options: nil).settings, native)
    }
  }

  func testReturningToOldValuesWhileOptionsChangedKeepsTheDraft() throws {
    try withDomains { store, host, app in
      try store.publish(.appDefaults)
      let opened = store.preview(in: app, options: nil)
      var native = Settings.appDefaults
      native.scenes = .newYear
      XCTAssertTrue(store.saveOptions(native, basedOn: store.load(host), in: host))
      let fresh = try JSONEncoder().encode(store.load(host))
      store.saveDraft(opened.settings, in: app, options: fresh)
      let reopened = store.preview(in: app, options: fresh)
      XCTAssertEqual(reopened.effective?.settings, native)
      XCTAssertEqual(reopened.settings, .appDefaults)
    }
  }

  func testUpgradeWithoutApplyKeepsExplicitlySavedDefaultDraft() throws {
    try withDomains { store, host, app in
      Settings.appDefaults.save(app)
      var tree = Settings.appDefaults
      tree.scenes = .newYear
      tree.save(host)
      let hint = try JSONEncoder().encode(store.load(host))
      let preview = store.preview(in: app, options: hint)
      XCTAssertEqual(preview.settings, .appDefaults)
      XCTAssertEqual(preview.effective?.settings, tree)
      store.saveDraft(tree, in: app, options: hint)
      XCTAssertEqual(store.preview(in: app, options: nil).settings, tree)
    }
  }

  func testUpgradeDefersDraftDecisionUntilApplyIsReadable() throws {
    try withDomains { store, host, app in
      var tree = Settings.appDefaults
      tree.scenes = .newYear
      tree.save(app)
      try store.publish(tree)
      var native = tree
      native.scenes = .eight
      XCTAssertTrue(store.saveOptions(native, basedOn: store.load(host), in: host))
      let hint = try JSONEncoder().encode(store.load(host))
      let url = try XCTUnwrap(store.url)
      let bytes = try Data(contentsOf: url)
      try FileManager.default.removeItem(at: url)
      XCTAssertEqual(store.preview(in: app, options: hint).settings, tree)
      try bytes.write(to: url)
      XCTAssertEqual(store.preview(in: app, options: hint).settings, native)
    }
  }

  func testUpgradeKeepsDraftEvenWhenNativeOptionsTemporarilyMatchIt() throws {
    try withDomains { store, host, app in
      var tree = Settings.appDefaults
      tree.scenes = .newYear
      tree.save(app)
      try store.publish(.appDefaults)
      XCTAssertTrue(store.saveOptions(tree, basedOn: store.load(host), in: host))
      let hint = try JSONEncoder().encode(store.load(host))
      XCTAssertEqual(store.preview(in: app, options: hint).settings, tree)
      XCTAssertTrue(store.saveOptions(.appDefaults, basedOn: store.load(host), in: host))
      let next = try JSONEncoder().encode(store.load(host))
      XCTAssertEqual(store.preview(in: app, options: next).settings, tree)
    }
  }

  func testExplicitKeepTakesPrecedenceEvenIfOptionsNowMatch() throws {
    try withDomains { store, host, app in
      try store.publish(.appDefaults)
      var tree = Settings.appDefaults
      tree.scenes = .newYear
      XCTAssertTrue(store.saveOptions(tree, basedOn: store.load(host), in: host))
      let same = try JSONEncoder().encode(store.load(host))
      store.saveDraft(tree, in: app, options: same)
      SaverSettings.Preview.keep(tree, in: app)
      XCTAssertTrue(store.saveOptions(.appDefaults, basedOn: store.load(host), in: host))
      let next = try JSONEncoder().encode(store.load(host))
      XCTAssertEqual(store.preview(in: app, options: next).settings, tree)
    }
  }

  func testInvalidHintsAndUnreadableFileCannotReplacePreview() throws {
    try withDomains { store, host, app in
      try store.publish(.appDefaults)
      let initial = store.preview(in: app, options: nil)
      for invalid in [Data("{}".utf8), Data(repeating: 0, count: 70_000)] {
        XCTAssertEqual(store.preview(in: app, options: invalid), initial)
      }
      var native = Settings()
      native.scenes = .eight
      XCTAssertTrue(store.saveOptions(native, basedOn: store.load(host), in: host))
      let valid = try JSONEncoder().encode(store.load(host))
      try Data("{}".utf8).write(to: store.url!)
      XCTAssertEqual(store.preview(in: app, options: valid).settings, .appDefaults)
      XCTAssertNil(store.lastPublished)
    }
  }
}
