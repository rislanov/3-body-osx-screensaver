import AppKit
import UniformTypeIdentifiers

final class SettingsPanel: NSObject, NSWindowDelegate {
  let window: NSWindow
  private var value: Settings
  private let changed: (Settings, _ importing: Bool) -> Bool
  private let replay: (() -> Settings?)?
  private let applyToSaver: ((Settings) throws -> SaverSettings.Installation)?
  private var draft: SaverSettings.Draft?
  private var effective: SaverSettings.Configuration?
  private let checkInMacOS: (() -> Void)?
  private var confirming = false
  private let status = NSTextField(wrappingLabelWithString: "")
  private var mode = NSPopUpButton(), scenes = NSPopUpButton(), speed = NSPopUpButton(),
    quality = NSPopUpButton()
  private var trail = NSSlider(), glow = NSSlider(), grid = NSSlider()
  private let seed = NSTextField()
  private let orbitCredit = NSTextField(labelWithString: "")
  private var randomStart = NSButton(
    checkboxWithTitle: "Randomize each start", target: nil, action: nil)
  init(
    settings: Settings, effective: SaverSettings.Configuration? = nil, replay: (() -> Settings?)? = nil,
    applyToSaver: ((Settings) throws -> SaverSettings.Installation)? = nil,
    checkInMacOS: (() -> Void)? = nil,
    changed: @escaping (Settings, _ importing: Bool) -> Bool
  ) {
    value = settings
    self.changed = changed
    self.effective = effective
    self.replay = replay
    self.applyToSaver = applyToSaver
    self.checkInMacOS = checkInMacOS
    draft = applyToSaver == nil ? nil :
      SaverSettings.Draft(initial: settings, published: effective?.settings)
    window = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 460, height: 530), styleMask: [.titled, .closable],
      backing: .buffered, defer: false)
    window.title = "ThreeBody · Settings"
    window.isReleasedWhenClosed = false
    super.init()
    if draft != nil {
      window.delegate = self
      // Allow Cmd-Q to reach the same confirmation as Close and Escape.
      window.preventsApplicationTerminationWhenModal = false
    }
    let root = NSStackView()
    root.orientation = .vertical
    root.alignment = .leading
    root.spacing = 12
    root.edgeInsets = NSEdgeInsets(top: 24, left: 28, bottom: 24, right: 28)
    window.contentView = root
    let title = NSTextField(
      labelWithString: applyToSaver == nil ? "Screen Saver Options" : "Customize Animation")
    title.font = .systemFont(ofSize: 18, weight: .medium)
    root.addArrangedSubview(title)
    mode.addItems(withTitles: VisualMode.allCases.map(\.rawValue))
    scenes.addItems(withTitles: SceneMode.allCases.map(\.rawValue))
    speed.addItems(withTitles: ["0.5×", "1×", "2×"])
    quality.addItems(withTitles: Quality.allCases.map(\.rawValue))
    func row(_ title: String, _ view: NSView) {
      let label = NSTextField(labelWithString: title)
      label.widthAnchor.constraint(equalToConstant: 115).isActive = true
      let r = NSStackView(views: [label, view])
      r.spacing = 12
      view.widthAnchor.constraint(equalToConstant: 245).isActive = true
      root.addArrangedSubview(r)
    }
    row("Visual mode", mode)
    row("Scenes", scenes)
    orbitCredit.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
    orbitCredit.textColor = .secondaryLabelColor
    root.addArrangedSubview(orbitCredit)
    row("Speed", speed)
    trail = NSSlider(
      value: settings.trailSeconds, minValue: 8, maxValue: 25, target: self,
      action: #selector(update))
    glow = NSSlider(
      value: settings.glow, minValue: 0.2, maxValue: 2, target: self, action: #selector(update))
    grid = NSSlider(
      value: settings.grid, minValue: 0, maxValue: 1.5, target: self, action: #selector(update))
    row("Trail · 8–25 s", trail)
    row("Glow", glow)
    row("Grid light", grid)
    row("Quality", quality)
    seed.stringValue = String(settings.seed)
    seed.target = self
    seed.action = #selector(update)
    randomStart.target = self
    randomStart.action = #selector(update)
    row("Start", randomStart)
    row("Fixed seed", seed)
    for p in [mode, scenes, speed, quality] {
      p.target = self
      p.action = #selector(update)
    }
    let buttons = NSStackView()
    buttons.spacing = 10
    for (name, action) in [
      ("Reset", #selector(reset)), ("Import…", #selector(importSettings)),
      ("Export…", #selector(exportSettings)),
    ] { buttons.addArrangedSubview(NSButton(title: name, target: self, action: action)) }
    if draft != nil {
      let load = NSButton(title: "Load Saver", target: self, action: #selector(loadSaver))
      load.toolTip = "Replace this preview with the last known screen saver settings."
      buttons.addArrangedSubview(load)
    }
    root.addArrangedSubview(buttons)
    let done = NSButton(title: "Done", target: self, action: #selector(done))
    if draft != nil {
      done.title = "Close"
      done.keyEquivalent = "\u{1b}"
      let apply = NSButton(title: "Apply to Screen Saver", target: self, action: #selector(apply))
      apply.keyEquivalent = "\r"
      let spacer = NSView()
      let actions = NSStackView(views: [spacer, done, apply])
      actions.spacing = 10
      actions.widthAnchor.constraint(equalToConstant: 400).isActive = true
      status.font = .systemFont(ofSize: 12, weight: .medium)
      root.addArrangedSubview(status)
      root.addArrangedSubview(actions)
    } else {
      done.keyEquivalent = "\r"
      buttons.addArrangedSubview(done)
      status.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
      status.textColor = .secondaryLabelColor
      root.addArrangedSubview(status)
    }
    status.widthAnchor.constraint(equalToConstant: 400).isActive = true
    sync()
  }
  func reload(_ settings: Settings, message: String = "") {
    value = settings
    sync()
    status.stringValue = message
  }
  private func clearStatus() {
    guard let draft else {
      status.stringValue = ""
      return
    }
    if draft.differsFromPublication(value) || draft.needsConfirmation(value) {
      status.stringValue = "Preview only. Apply to update the saver or click Load Saver to use its settings."
    } else if draft.published != nil {
      status.stringValue = "These match the last known screen saver settings."
    } else {
      status.stringValue = "Click Apply to Screen Saver to save this animation."
    }
  }
  private func sync() {
    clearStatus()
    mode.selectItem(withTitle: value.mode.rawValue)
    scenes.selectItem(withTitle: value.scenes.rawValue)
    speed.selectItem(at: [0.5, 1, 2].firstIndex(of: value.speed) ?? 1)
    quality.selectItem(withTitle: value.quality.rawValue)
    trail.doubleValue = value.trailSeconds
    glow.doubleValue = value.glow
    grid.doubleValue = value.grid
    seed.stringValue = String(value.seed)
    randomStart.state = value.randomizeStart == false ? .off : .on
    syncSceneControls()
  }
  private func syncSceneControls() {
    let tree = value.scenes == .newYear
    mode.isEnabled = !tree
    grid.isEnabled = !tree
    trail.isEnabled = !tree
    randomStart.isEnabled = !tree
    seed.isEnabled = !tree && randomStart.state == .off
    let credit = tree ? "21.542p1-D1-36-1" : "\(Orbit.ids.count) orbits"
    orbitCredit.stringValue = "\(credit) · Three-Body Catalogue · M. Šuvakov · CC BY 4.0"
    orbitCredit.isHidden = !tree && value.scenes != .choreography
  }
  @objc private func update() { _ = commitEdits() }
  private func commitEdits() -> Bool {
    let previous = value
    value.mode = VisualMode(rawValue: mode.titleOfSelectedItem ?? "") ?? value.mode
    let selection = SceneMode(rawValue: scenes.titleOfSelectedItem ?? "") ?? value.scenes
    if selection != value.scenes || (randomStart.state == .on && value.randomizeStart == false)
      || UInt64(seed.stringValue) != value.seed {
      value.orbitReplay = nil
    }
    value.scenes = selection
    value.speed = [0.5, 1, 2][max(0, speed.indexOfSelectedItem)]
    value.quality = Quality(rawValue: quality.titleOfSelectedItem ?? "") ?? .auto
    value.trailSeconds = trail.doubleValue
    value.glow = glow.doubleValue
    value.grid = grid.doubleValue
    value.seed = UInt64(seed.stringValue) ?? value.seed
    value.randomizeStart = randomStart.state == .on
    syncSceneControls()
    value.sanitize()
    if previous == value { return true }
    clearStatus()
    return changed(value, false)
  }
  @objc private func loadSaver() {
    guard let latest = OptionsHandoff.preview(in: .standard).effective else {
      status.stringValue = "Open ThreeBody Options in System Settings first, then try again."
      return
    }
    effective = latest
    value = latest.settings
    draft = SaverSettings.Draft(initial: value, published: value)
    sync()
    _ = changed(value, true)
  }
  @objc private func reset() {
    value = .appDefaults
    sync()
    _ = changed(value, false)
  }
  @objc private func apply() {
    guard commitEdits() else { return }
    _ = publish()
  }

  private func publish() -> Bool {
    guard let applyToSaver else { return false }
    if OptionsHandoff.preview(in: .standard).effective != effective {
      let alert = NSAlert()
      alert.messageText = "Screen saver settings changed"
      alert.informativeText = "Applying this preview will replace the newer settings."
      alert.addButton(withTitle: "Cancel")
      alert.addButton(withTitle: "Replace Settings")
      guard alert.runModal() == .alertSecondButtonReturn else { return false }
    }
    do {
      let installation = try applyToSaver(value)
      let saved = NSAlert()
      switch installation {
      case .ready:
        saved.messageText = "Screen saver settings saved"
        saved.informativeText =
          "Allow a few seconds for the screen saver to update. To see changes from Options here, "
          + "update both the saver and Preview to 0.5.3 or later.\n\n"
          + "To check, select ThreeBody in macOS and click the preview at the top, even if it’s black. "
          + "If the old animation plays, exit full screen, quit System Settings (⌘Q) and reopen it. "
          + "If it persists, install the latest ThreeBody package with System Settings closed."
      case .missing:
        saved.messageText = "Settings saved. Install the screen saver to use them."
        saved.informativeText =
          "Open ThreeBody.saver from the extracted ZIP or run the ThreeBody installer. "
          + "Then choose ThreeBody in System Settings."
      case .outdated:
        saved.messageText = "Settings saved. Update the screen saver to use them."
        saved.informativeText =
          "Install ThreeBody 0.5.0 or later. Older screen savers can’t read these settings."
      case .mixed:
        saved.messageText = "Settings saved. Two versions of ThreeBody are installed."
        saved.informativeText =
          "An older copy may ignore these settings. Leave both copies in place until you’ve read "
          + "how to switch to the updated screen saver."
      }
      saved.addButton(withTitle: "Done")
      if installation == .ready, checkInMacOS != nil {
        saved.addButton(withTitle: "Check in macOS")
      } else if installation == .mixed {
        saved.addButton(withTitle: "Open Upgrade Guide")
      }
      saved.window.preventsApplicationTerminationWhenModal = true
      let response = saved.runModal()
      finish()
      if response == .alertSecondButtonReturn {
        if installation == .mixed {
          let guide = "https://github.com/rislanov/3-body-osx-screensaver/blob/main/docs/"
            + "RELEASING.md#moving-from-a-per-user-installation"
          NSWorkspace.shared.open(URL(string: guide)!)
        } else {
          checkInMacOS?()
        }
      }
      return true
    } catch {
      status.stringValue = "Could not confirm your changes. Try applying again."
      NSAlert(error: error).beginSheetModal(for: window)
      return false
    }
  }

  @objc private func done() { _ = requestClose() }

  func windowShouldClose(_ sender: NSWindow) -> Bool {
    _ = requestClose()
    return false // requestClose ends the sheet itself
  }

  func requestClose() -> Bool {
    guard !confirming, window.attachedSheet == nil, commitEdits() else { return false }
    if draft?.needsConfirmation(value) == true {
      confirming = true
      defer { confirming = false }
      let alert = NSAlert()
      alert.messageText = "Apply changes to your screen saver?"
      alert.informativeText =
        "Keep in Preview saves your changes in ThreeBodyPreview only. Your screen saver stays as it is."
      alert.addButton(withTitle: "Apply to Screen Saver")
      alert.addButton(withTitle: "Keep in Preview")
      alert.addButton(withTitle: "Cancel").keyEquivalent = "\u{1b}"
      alert.window.preventsApplicationTerminationWhenModal = true
      switch alert.runModal() {
      case .alertFirstButtonReturn: return publish()
      case .alertSecondButtonReturn: SaverSettings.Preview.keep(value, in: .standard)
      default: return false
      }
    }
    finish()
    return true
  }

  private func finish() {
    if let parent = window.sheetParent { parent.endSheet(window) } else { window.close() }
  }

  @objc private func importSettings() {
    let p = NSOpenPanel()
    p.allowedContentTypes = [.json]
    p.canChooseDirectories = false
    p.beginSheetModal(for: window) { response in
      guard response == .OK, let url = p.url else { return }
      do {
        var s = try JSONDecoder().decode(Settings.self, from: Data(contentsOf: url))
        // Previous Choreography exports only had Dragonfly and a phase seed.
        if s.scenes == .choreography && s.randomizeStart == false && s.orbitReplay == nil {
          s.orbitReplay = OrbitDeck(startingWith: "dragonfly")
        }
        s.sanitize()
        self.value = s
        self.sync()
        _ = self.changed(s, true)
      } catch {
        let a = NSAlert(error: error)
        a.beginSheetModal(for: self.window)
      }
    }
  }
  @objc private func exportSettings() {
    guard commitEdits() else { return }
    let p = NSSavePanel()
    p.allowedContentTypes = [.json]
    p.nameFieldStringValue = "ThreeBody.json"
    p.beginSheetModal(for: window) { response in
      guard response == .OK, let url = p.url else { return }
      do {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        var exported = self.replay?() ?? self.value
        // The system can open the sheet without a running renderer.
        if exported.scenes == .choreography && exported.orbitReplay == nil {
          exported = Scene.launch(settings: exported).replaySettings
        }
        try encoder.encode(exported).write(to: url, options: .atomic)
      } catch {
        let a = NSAlert(error: error)
        a.beginSheetModal(for: self.window)
      }
    }
  }
}
