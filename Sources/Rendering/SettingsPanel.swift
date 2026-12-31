import AppKit
import UniformTypeIdentifiers

final class SettingsPanel: NSObject {
  let window: NSWindow
  private var value: Settings
  private let changed: (Settings, _ importing: Bool) -> Void
  private let replay: (() -> Settings?)?
  private var mode = NSPopUpButton(), scenes = NSPopUpButton(), speed = NSPopUpButton(),
    quality = NSPopUpButton()
  private var trail = NSSlider(), glow = NSSlider(), grid = NSSlider()
  private let seed = NSTextField()
  private let orbitCredit = NSTextField(labelWithString: "")
  private var randomStart = NSButton(
    checkboxWithTitle: "Randomize each start", target: nil, action: nil)
  init(
    settings: Settings, replay: (() -> Settings?)? = nil,
    changed: @escaping (Settings, _ importing: Bool) -> Void
  ) {
    value = settings
    self.changed = changed
    self.replay = replay
    window = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 460, height: 540), styleMask: [.titled, .closable],
      backing: .buffered, defer: false)
    window.title = "ThreeBody · Settings"
    window.isReleasedWhenClosed = false
    super.init()
    let root = NSStackView()
    root.orientation = .vertical
    root.alignment = .leading
    root.spacing = 16
    root.edgeInsets = NSEdgeInsets(top: 24, left: 28, bottom: 24, right: 28)
    window.contentView = root
    let title = NSTextField(labelWithString: "A little gravity. A lot of quiet.")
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
      ("Export…", #selector(exportSettings)), ("Done", #selector(done)),
    ] { buttons.addArrangedSubview(NSButton(title: name, target: self, action: action)) }
    root.addArrangedSubview(buttons)
    sync()
  }
  private func sync() {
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
  @objc private func update() {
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
    changed(value, false)
  }
  @objc private func reset() {
    value = .appDefaults
    sync()
    changed(value, false)
  }
  @objc private func done() {
    update()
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
        self.changed(s, true)
      } catch {
        let a = NSAlert(error: error)
        a.beginSheetModal(for: self.window)
      }
    }
  }
  @objc private func exportSettings() {
    update()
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
