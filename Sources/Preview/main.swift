import AppKit
import MetalKit
import ScreenSaver

final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
  var window: NSWindow!
  var renderer: Renderer!
  var metal: MTKView!
  var timer: Timer?
  var lastTime: Double?
  var paused = false
  var panel: SettingsPanel?
  var controls: NSVisualEffectView!
  var diagnostics = NSTextField(labelWithString: "")
  var subtitle = NSTextField(labelWithString: "")
  var lastTitleUpdate = 0.0
  var benchmarkActivity: NSObjectProtocol?
  var benchmarkStart: Double?
  var frameIntervals: [Double] = []
  var memorySamples: [UInt64] = []
  var benchmarkLastFrame: Double?
  let defaults = UserDefaults.standard
  let args = CommandLine.arguments
  func argument(_ name: String) -> String? {
    guard let i = args.firstIndex(of: name), i + 1 < args.count else { return nil }
    return args[i + 1]
  }
  // The installer link only brings Preview forward. A cold launch creates
  // the window in applicationDidFinishLaunching.
  func application(_ application: NSApplication, open urls: [URL]) {
    guard urls.contains(where: { $0.absoluteString == "threebodypreview://open" }),
      let window else { return }
    window.makeKeyAndOrderFront(nil)
    application.activate(ignoringOtherApps: true)
  }
  private var preview: SaverSettings.Preview?

  func applicationDidBecomeActive(_ notification: Notification) {
    refreshPreview()
  }

  private func refreshPreview() {
    guard let renderer, let window, window.attachedSheet == nil, let previous = preview else { return }
    let latest = OptionsHandoff.preview(in: defaults)
    preview = latest
    let comparison = SaverSettings.Draft(initial: previous.settings, published: latest.settings)
    guard comparison.differsFromPublication(previous.settings) else { return }
    renderer.scene = Scene.launch(settings: latest.settings, history: defaults)
    lastTime = nil
  }

  func applicationDidFinishLaunching(_ notification: Notification) {
    NSApp.setActivationPolicy(.regular)
    do {
      if !args.contains(where: { $0.hasPrefix("--") }) {
        preview = OptionsHandoff.preview(in: defaults)
      }
      var settings = preview?.settings ?? Settings.load(defaults)
      if let seed = argument("--seed").flatMap(UInt64.init) {
        settings.seed = seed
        settings.orbitReplay = nil
        settings.randomizeStart = false
      }
      if let q = argument("--quality").flatMap({ Quality(rawValue: $0.capitalized) }) {
        settings.quality = q
      }
      if argument("--benchmark") != nil {
        benchmarkActivity = ProcessInfo.processInfo.beginActivity(
          options: [.userInitiated, .latencyCritical], reason: "ThreeBody renderer benchmark")
      }
      if argument("--mode") == "cinematic" { settings.mode = .cinematic }
      if argument("--mode") == "fabric" { settings.mode = .fabric }
      let index = argument("--preset").flatMap { id in Preset.catalog.firstIndex { $0.id == id } }
      if argument("--preset") == "new-year" {
        settings.scenes = .newYear
        settings.presetID = nil
        settings.orbitReplay = nil
      } else if let id = argument("--preset"), id == "choreography" || (index == nil && Orbit.ids.contains(id)) {
        settings.scenes = .choreography
        settings.presetID = nil
        settings.orbitReplay = OrbitDeck(startingWith: id)
      } else if index != nil && (settings.scenes == .choreography || settings.scenes == .newYear) {
        settings.scenes = .auto
      }
      let automated = ["--snapshot", "--capture", "--benchmark", "--lifecycle-test"].contains {
        args.contains($0)
      }
      renderer = try Renderer(
        scene: Scene(
          settings: settings,
          seed: settings.randomizeStart == false ? settings.seed : UInt64.random(in: .min ... .max),
          presetIndex: index, history: automated ? nil : defaults), bundle: .main)
      let size = argument("--size")?.split(separator: "x").compactMap { Int($0) } ?? [1440, 900]
      let width = size.count == 2 ? max(1, min(8192, size[0])) : 1440
      let height = size.count == 2 ? max(1, min(8192, size[1])) : 900
      let windowScale = min(1, min(1440.0 / Double(width), 900.0 / Double(height)))
      window = NSWindow(
        contentRect: NSRect(
          x: 0, y: 0, width: max(640, Double(width) * windowScale),
          height: max(400, Double(height) * windowScale)),
        styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
        backing: .buffered, defer: false)
      window.title = "ThreeBodyPreview"
      window.titleVisibility = .hidden
      window.titlebarAppearsTransparent = true
      window.backgroundColor = .black
      window.collectionBehavior = [.fullScreenPrimary]
      window.minSize = NSSize(width: 640, height: 400)
      window.delegate = self
      metal = MTKView(frame: window.contentView!.bounds, device: renderer.device)
      renderer.configure(metal)
      metal.autoresizingMask = [.width, .height]
      window.contentView = metal
      if let pixels = argument("--pixels")?.split(separator: "x").compactMap({ Int($0) }),
        pixels.count == 2, pixels.allSatisfy({ $0 > 0 && $0 <= 8192 })
      {
        metal.autoResizeDrawable = false
        metal.drawableSize = CGSize(width: pixels[0], height: pixels[1])
      }
      setupControls()
      setupMenu()
      window.center()
      window.makeKeyAndOrderFront(nil)
      NSApp.activate(ignoringOtherApps: true)
      if let destination = argument("--snapshot") {
        DispatchQueue.main.async {
          do {
            let time = max(0, min(3600, self.argument("--time").flatMap(Double.init) ?? 0))
            self.renderer.scene.viewportAspect = Double(width) / Double(height)
            for _ in 0..<Int(time * 60) { self.renderer.scene.advance(seconds: 1 / 60) }
            let rep = try self.renderer.snapshot(width: width, height: height)
            try rep.representation(using: .png, properties: [:])!.write(
              to: URL(fileURLWithPath: destination))
          } catch { NSLog("Snapshot failed: %@", String(describing: error)) }
          NSApp.terminate(nil)
        }
        return
      }
      if let destination = argument("--capture") {
        DispatchQueue.main.async {
          self.capture(destination: destination, width: width, height: height)
        }
        return
      }
      if args.contains("--lifecycle-test") {
        DispatchQueue.main.async { self.lifecycleTest() }
        return
      }
      NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
        guard let self, self.window.isKeyWindow, !(self.window.firstResponder is NSTextView),
          event.modifierFlags.intersection([.command, .control, .option]).isEmpty
        else { return event }
        switch event.charactersIgnoringModifiers?.lowercased() {
        case " ": self.pause(nil)
        case "n": self.next(nil)
        case "r": self.restart(nil)
        case "f": self.fullscreen(nil)
        case "d": self.diagnostics.isHidden.toggle()
        case "h": self.controls.isHidden.toggle()
        case ",": self.settings(nil)
        default: return event
        }
        return nil
      }
      startTimer()
    } catch {
      NSAlert(error: error).runModal()
      NSApp.terminate(nil)
    }
  }
  func startTimer() {
    timer = Timer(
      timeInterval: FramePacer.interval, target: self, selector: #selector(frame), userInfo: nil,
      repeats: true)
    timer!.tolerance = 0.001
    RunLoop.main.add(timer!, forMode: .common)
  }
  @objc func frame() {
    guard window.isVisible, !window.isMiniaturized,
      argument("--benchmark") != nil || window.occlusionState.contains(.visible)
    else {
      lastTime = nil
      return
    }
    renderer.scene.viewportAspect = max(
      0.25, metal.drawableSize.width / max(1, metal.drawableSize.height))
    let now = CACurrentMediaTime()
    if !paused, let lastTime { renderer.scene.advance(seconds: now - lastTime) }
    lastTime = now
    let drawn =
      argument("--benchmark") != nil
      ? renderer.benchmarkFrame(
        width: Int(metal.drawableSize.width), height: Int(metal.drawableSize.height))
      : renderer.draw(view: metal)
    if let duration = argument("--benchmark").flatMap(Double.init) {
      if benchmarkStart == nil { benchmarkStart = now + 3 }
      if now >= benchmarkStart! {
        if drawn {
          if let last = benchmarkLastFrame {
            frameIntervals.append(now - last)
          } else {
            // The first frame starts the measurement. Count complete intervals.
            benchmarkStart = now
          }
          benchmarkLastFrame = now
        }
        if now > benchmarkStart!, now - benchmarkStart! >= duration {
          renderer.drain()
          let sorted = frameIntervals.sorted()
          let report: [String: Any] = [
            "seconds": now - benchmarkStart!, "frames": frameIntervals.count,
            "fps": Double(frameIntervals.count) / (now - benchmarkStart!),
            "p95FrameIntervalMS": sorted.isEmpty
              ? 0 : sorted[min(sorted.count - 1, Int(Double(sorted.count) * 0.95))] * 1000,
            "renderer": renderer.metrics, "width": metal.drawableSize.width,
            "height": metal.drawableSize.height, "mode": renderer.scene.settings.mode.rawValue,
            "quality": renderer.scene.settings.quality.rawValue, "battery": Renderer.onBattery,
            "macOS": ProcessInfo.processInfo.operatingSystemVersionString,
            "memoryFootprintBytes": memorySamples,
          ]
          if let data = try? JSONSerialization.data(
            withJSONObject: report, options: [.prettyPrinted, .sortedKeys])
          {
            try? data.write(
              to: URL(fileURLWithPath: argument("--log") ?? "/tmp/ThreeBody-benchmark.json"))
          }
          NSApp.terminate(nil)
          return
        }
      }
    }
    if now - lastTitleUpdate > 1 {
      subtitle.stringValue = renderer.scene.newYear != nil
        ? "New Year  ·  21.542p1-D1-36-1"
        : "\(renderer.scene.title)  ·  \(renderer.scene.settings.mode.rawValue)"
      diagnostics.stringValue =
        renderer.metrics
        + String(
          format: "\nSimulation %.3f · seed %llu · %@", renderer.scene.simulationTime,
          renderer.scene.episodeSeed, renderer.scene.lastTransitionReason)
      if benchmarkStart != nil { memorySamples.append(Self.footprint()) }
      lastTitleUpdate = now
    }
  }
  static func footprint() -> UInt64 {
    var info = task_vm_info_data_t()
    var count = mach_msg_type_number_t(
      MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<integer_t>.size)
    let result = withUnsafeMutablePointer(to: &info) { p in
      p.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
        task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
      }
    }
    return result == KERN_SUCCESS ? info.phys_footprint : 0
  }
  func setupControls() {
    controls = NSVisualEffectView()
    controls.material = .hudWindow
    controls.blendingMode = .withinWindow
    controls.state = .active
    controls.wantsLayer = true
    controls.layer?.cornerRadius = 18
    controls.translatesAutoresizingMaskIntoConstraints = false
    metal.addSubview(controls)
    let name = NSTextField(labelWithString: "T H R E E B O D Y")
    name.font = .systemFont(ofSize: 11, weight: .semibold)
    name.textColor = .white
    subtitle.font = .systemFont(ofSize: 11)
    subtitle.textColor = .secondaryLabelColor
    let titles = NSStackView(views: [name, subtitle])
    titles.orientation = .vertical
    titles.alignment = .leading
    titles.spacing = 5
    subtitle.lineBreakMode = .byTruncatingTail
    titles.widthAnchor.constraint(equalToConstant: 240).isActive = true
    let stack = NSStackView(views: [titles])
    stack.spacing = 12
    stack.translatesAutoresizingMaskIntoConstraints = false
    for (title, action, tip) in [
      ("Pause", #selector(pause(_:)), "Space · Pause / resume"),
      ("Next", #selector(next(_:)), "N · Next scene"),
      ("⛶", #selector(fullscreen(_:)), "F · Full screen"),
    ] {
      let b = NSButton(title: title, target: self, action: action)
      b.bezelStyle = .rounded
      b.toolTip = tip
      stack.addArrangedSubview(b)
    }
    let choose = NSButton(
      title: "Choose Screen Saver in macOS", target: self, action: #selector(openScreenSaverSettings(_:)))
    let customize = NSButton(
      title: "Customize Animation", target: self, action: #selector(settings(_:)))
    customize.toolTip = "⌘, · Change the scene and apply it to your screen saver."
    let installation = NSStackView(views: [choose, customize])
    installation.spacing = 12
    let instructions = NSTextField(wrappingLabelWithString:
      "In macOS, choose Custom if shown. Scroll down to Other → Show All, then scroll down again, select ThreeBody and click Done.")
    instructions.font = .systemFont(ofSize: 12)
    instructions.widthAnchor.constraint(equalToConstant: 480).isActive = true
    let content = NSStackView(views: [stack, installation, instructions])
    content.orientation = .vertical
    content.alignment = .leading
    content.spacing = 12
    content.translatesAutoresizingMaskIntoConstraints = false
    controls.addSubview(content)
    NSLayoutConstraint.activate([
      controls.centerXAnchor.constraint(equalTo: metal.centerXAnchor),
      controls.bottomAnchor.constraint(equalTo: metal.bottomAnchor, constant: -24),
      content.leadingAnchor.constraint(equalTo: controls.leadingAnchor, constant: 20),
      content.trailingAnchor.constraint(equalTo: controls.trailingAnchor, constant: -20),
      content.topAnchor.constraint(equalTo: controls.topAnchor, constant: 16),
      content.bottomAnchor.constraint(equalTo: controls.bottomAnchor, constant: -16),
    ])
    diagnostics.font = .monospacedSystemFont(ofSize: 11, weight: .regular)
    diagnostics.textColor = .secondaryLabelColor
    diagnostics.maximumNumberOfLines = 3
    diagnostics.isHidden = true
    diagnostics.translatesAutoresizingMaskIntoConstraints = false
    metal.addSubview(diagnostics)
    NSLayoutConstraint.activate([
      diagnostics.leadingAnchor.constraint(equalTo: metal.leadingAnchor, constant: 24),
      diagnostics.topAnchor.constraint(equalTo: metal.topAnchor, constant: 48),
    ])
  }
  @objc func openScreenSaverSettings(_ sender: Any?) {
    // Tahoe moved Screen Saver into Wallpaper settings.
    let destination: String
    if #available(macOS 26, *) {
      destination = "com.apple.Wallpaper-Settings.extension?ScreenSaver"
    } else {
      destination = "com.apple.ScreenSaver-Settings.extension"
    }
    let url = URL(string: "x-apple.systempreferences:\(destination)")!
    guard NSWorkspace.shared.open(url) else {
      let alert = NSAlert()
      alert.messageText = "Choose Screen Saver in macOS"
      alert.informativeText =
        "In System Settings, find Screen Saver. Choose Custom if shown, then scroll to Other → Show All and scroll down again to ThreeBody. If it’s missing, install the ThreeBody package first."
      alert.addButton(withTitle: "OK")
      alert.beginSheetModal(for: window)
      return
    }
  }

  func setupMenu() {
    let bar = NSMenu()
    let appItem = NSMenuItem()
    let viewItem = NSMenuItem()
    bar.addItem(appItem)
    bar.addItem(viewItem)
    let app = NSMenu()
    appItem.submenu = app
    app.addItem(withTitle: "Customize Animation…", action: #selector(settings(_:)), keyEquivalent: ",")
      .target = self
    app.addItem(
      withTitle: "Choose Screen Saver in macOS", action: #selector(openScreenSaverSettings(_:)),
      keyEquivalent: "").target = self
    app.addItem(withTitle: "Close", action: #selector(closeWindow(_:)), keyEquivalent: "w")
      .target = self
    app.addItem(.separator())
    app.addItem(
      withTitle: "Quit ThreeBodyPreview", action: #selector(NSApplication.terminate(_:)),
      keyEquivalent: "q")
    let view = NSMenu(title: "View")
    viewItem.submenu = view
    for (title, action, key) in [
      ("Pause / Resume", #selector(pause(_:)), "p"), ("Next Scene", #selector(next(_:)), "n"),
      ("Restart", #selector(restart(_:)), "r"), ("Full Screen", #selector(fullscreen(_:)), "f"),
    ] { view.addItem(withTitle: title, action: action, keyEquivalent: key).target = self }
    NSApp.mainMenu = bar
  }
  @objc func pause(_ sender: Any?) {
    paused.toggle()
    lastTime = nil
  }
  @objc func next(_ sender: Any?) { renderer.scene.next() }
  @objc func restart(_ sender: Any?) {
    renderer.scene.restart()
    lastTime = nil
  }
  @objc func fullscreen(_ sender: Any?) { window.toggleFullScreen(nil) }
  private static func applyToSaver(_ settings: Settings) throws -> SaverSettings.Installation {
    try SaverSettings.current.publish(settings)
    let folders = FileManager.default.urls(for: .libraryDirectory, in: [.userDomainMask, .localDomainMask])
    let builds = folders.compactMap { folder -> Int? in
      let info = folder.appendingPathComponent("Screen Savers/ThreeBody.saver/Contents/Info.plist")
      guard let data = try? Data(contentsOf: info),
        let plist = try? PropertyListDecoder().decode(SaverInfo.self, from: data) else { return nil }
      return Int(plist.CFBundleVersion)
    }
    return SaverSettings.Installation(builds: builds)
  }
  private struct SaverInfo: Decodable { let CFBundleVersion: String }
  @objc func settings(_ sender: Any?) {
    guard window.attachedSheet == nil else { return }
    refreshPreview()
    let initial = preview ?? OptionsHandoff.preview(in: defaults)
    panel = SettingsPanel(
      settings: renderer.scene.settings,
      effective: initial.effective,
      replay: { [weak self] in self?.renderer.scene.replaySettings },
      applyToSaver: { [weak self] settings in
        let installation = try Self.applyToSaver(settings)
        if let self {
          settings.save(self.defaults)
          self.defaults.set(false, forKey: SaverSettings.Preview.draftKey)
          self.preview = OptionsHandoff.preview(in: self.defaults)
        }
        return installation
      },
      checkInMacOS: { [weak self] in self?.openScreenSaverSettings(nil) }
    ) { [weak self] s, importing in
      guard let self else { return false }
      self.preview = OptionsHandoff.saveDraft(s, in: self.defaults)
      self.renderer.scene.apply(s, importing: importing)
      if importing { self.lastTime = nil }
      return true
    }
    window.beginSheet(panel!.window) { [weak self] _ in self?.refreshPreview() }
  }
  @objc func closeWindow(_ sender: Any?) {
    if window.attachedSheet == nil {
      window.performClose(sender)
    } else if let panel, panel.window.sheetParent != nil {
      _ = panel.requestClose()
    }
  }

  func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
    guard let panel, panel.window.sheetParent != nil else { return .terminateNow }
    return panel.requestClose() ? .terminateNow : .terminateCancel
  }

  func windowWillClose(_ notification: Notification) { NSApp.terminate(nil) }
  func applicationWillTerminate(_ notification: Notification) {
    timer?.invalidate()
    renderer?.drain()
    if let benchmarkActivity { ProcessInfo.processInfo.endActivity(benchmarkActivity) }
  }
  func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
  func capture(destination: String, width: Int, height: Int) {
    do {
      try Capture.run(
        renderer: renderer, destination: URL(fileURLWithPath: destination), width: width,
        height: height, video: !args.contains("--no-video"))
      NSApp.terminate(nil)
    } catch {
      try? String(describing: error).write(
        toFile: destination + "/capture-error.txt", atomically: true, encoding: .utf8)
      NSApp.terminate(nil)
    }
  }
  // Nested run loops can be occluded by another app during automation.
  // Control exposure independently of focus, just like the Settings host.
  private final class PreviewWindow: NSWindow {
    var covered = false {
      didSet {
        NotificationCenter.default.post(
          name: NSWindow.didChangeOcclusionStateNotification, object: self)
      }
    }
    override var occlusionState: NSWindow.OcclusionState { covered ? [] : [.visible] }
  }

  private func testFullscreenExit(_ type: ScreenSaverView.Type) throws {
    let frame = NSRect(x: 0, y: 0, width: 320, height: 200)
    // In Settings both views can report isPreview == false.
    let preview = type.init(frame: frame, isPreview: false)!
    let host = PreviewWindow(
      contentRect: frame, styleMask: .borderless, backing: .buffered, defer: false)
    host.contentView?.addSubview(preview)
    host.orderBack(nil)
    defer {
      host.orderOut(nil)
      preview.stopAnimation()
      preview.removeFromSuperview()
    }
    preview.startAnimation()
    enum Exit: CaseIterable {
      case noPeer, normal, reversed, secondStop, detach, hostRestart, stillRunning, occluded
      case inactiveRestart, stalePeer, cancelWhileCovered
    }
    for scenario in Exit.allCases {
      let fullscreen = type.init(frame: frame, isPreview: false)!
      if scenario == .inactiveRestart { preview.stopAnimation() }
      preview.setValue(true, forKey: "diagnosticEngineRunning")
      preview.startAnimation()
      fullscreen.setValue(true, forKey: "diagnosticEngineRunning")
      metal.addSubview(fullscreen)
      if scenario != .noPeer { fullscreen.startAnimation() }
      preview.setValue(scenario == .stillRunning, forKey: "diagnosticEngineRunning")
      if scenario == .reversed { preview.stopAnimation() }
      fullscreen.removeFromSuperview()
      if scenario == .stalePeer { RunLoop.current.run(until: Date(timeIntervalSinceNow: 1.2)) }
      if scenario != .reversed { preview.stopAnimation() }
      guard !preview.isAnimating, !fullscreen.isAnimating, preview.subviews.isEmpty,
        fullscreen.subviews.isEmpty
      else { throw RenderError.unavailable("FAIL: exit did not release both views") }

      switch scenario {
      case .secondStop: preview.stopAnimation()
      case .detach:
        preview.removeFromSuperview()
        host.contentView?.addSubview(preview)
      case .occluded, .cancelWhileCovered: host.covered = true
      case .hostRestart: preview.startAnimation()
      default: break
      }
      let restarted = preview.subviews.first
      let wait = scenario == .stillRunning || scenario == .noPeer || scenario == .stalePeer
        ? 1.3 : 0.5
      RunLoop.current.run(until: Date(timeIntervalSinceNow: wait))
      if host.covered {
        guard preview.subviews.isEmpty else {
          throw RenderError.unavailable("FAIL: restarted a covered preview")
        }
        if scenario == .cancelWhileCovered { preview.stopAnimation() }
        host.covered = false
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.5))
      }
      preview.setValue(false, forKey: "diagnosticEngineRunning")
      guard fullscreen.subviews.isEmpty, !fullscreen.isAnimating else {
        throw RenderError.unavailable("FAIL: revived fullscreen renderer")
      }
      switch scenario {
      case .normal, .reversed, .hostRestart, .occluded, .inactiveRestart:
        guard preview.isAnimating, preview.subviews.count == 1,
          restarted == nil || restarted === preview.subviews.first
        else { throw RenderError.unavailable("FAIL: preview restart after \(scenario)") }
        guard (preview.value(forKey: "diagnosticSubmittedFrames") as! Int) > 0 else {
          throw RenderError.unavailable("FAIL: recovered preview did not render")
        }
      default:
        guard !preview.isAnimating, preview.subviews.isEmpty else {
          throw RenderError.unavailable("FAIL: stale preview restart after \(scenario)")
        }
        preview.startAnimation()
      }
    }
  }

  private func testSettingsRefresh(_ type: ScreenSaverView.Type) throws {
    let view = type.init(frame: NSRect(x: 0, y: 0, width: 320, height: 200), isPreview: false)!
    metal.addSubview(view)
    defer {
      view.stopAnimation()
      view.removeFromSuperview()
    }
    var settings = Settings.appDefaults
    settings.scenes = .newYear
    settings.save(UserDefaults(suiteName: SaverSettings.lifecycleID)!)
    view.startAnimation()
    let surface = view.subviews.first as? MTKView
    let renderer = surface?.delegate
    func check(_ scene: SceneMode) throws {
      guard let surface, let renderer, surface.delegate === renderer,
        view.subviews.count == 1, view.subviews.first === surface,
        view.value(forKey: "diagnosticScene") as? String == scene.rawValue
      else { throw RenderError.unavailable("FAIL: retained view failed to show " + scene.rawValue) }
    }
    try check(.newYear)
    settings.scenes = .eight
    try SaverSettings.current.publish(settings)
    view.startAnimation()
    try check(.eight)
    settings.scenes = .newYear
    try SaverSettings.current.publish(settings)
    for _ in 0..<120 { autoreleasepool { view.animateOneFrame() } }
    try check(.newYear)
    view.startAnimation()
    try check(.newYear)

    // Exercise the actual native controls and a separate Preview defaults domain.
    func controls(_ root: NSView) -> [NSPopUpButton] {
      if let popup = root as? NSPopUpButton { return [popup] }
      return root.subviews.flatMap(controls)
    }
    let id = SaverSettings.lifecycleID + "-preview"
    let appDefaults = UserDefaults(suiteName: id)!
    defer { appDefaults.removePersistentDomain(forName: id) }
    guard let content = view.configureSheet?.contentView,
      let quality = controls(content).first(where: { $0.itemTitles.contains(Quality.low.rawValue) })
    else { throw RenderError.unavailable("FAIL: Quality missing in Options") }
    for mode in [Quality.auto, .high, .low] {
      quality.selectItem(withTitle: mode.rawValue)
      guard quality.sendAction(quality.action, to: quality.target),
        OptionsHandoff.preview(in: appDefaults).settings.quality == mode
      else { throw RenderError.unavailable("FAIL: Options did not reach Preview") }
      view.animateOneFrame()
      guard abs(view.animationTimeInterval - 1.0 / 30) < 0.00001 else {
        throw RenderError.unavailable("FAIL: expected 30 FPS in " + mode.rawValue)
      }
    }
    try SaverSettings.current.publish(settings)
    guard OptionsHandoff.preview(in: appDefaults).settings.quality == .auto
    else { throw RenderError.unavailable("FAIL: stale Options replaced newer Apply") }
  }

  func lifecycleTest() {
    do {
      let url = Bundle.main.bundleURL.deletingLastPathComponent().appendingPathComponent(
        "ThreeBody.saver")
      guard let bundle = Bundle(url: url), bundle.load(),
        let type = bundle.principalClass as? ScreenSaverView.Type
      else { throw RenderError.unavailable("Saver bundle failed to load") }
      let directory = SaverSettings.lifecycleURL.deletingLastPathComponent()
      try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
      defer {
        try? FileManager.default.removeItem(at: directory)
        OptionsHandoff.board.releaseGlobally()
        UserDefaults.standard.removePersistentDomain(forName: SaverSettings.lifecycleID)
      }
      var log = ["Loaded development saver from \(url.path)"]
      try testSettingsRefresh(type)
      log.append("Retained view picked up Apply on repeated start and without restart")
      log.append("Native Options reached Preview and the next Apply took precedence")
      try testFullscreenExit(type)
      log.append("Fullscreen exit, reverse order and cancellation checks completed")
      var retainedViews: [ScreenSaverView] = []
      for cycle in 0..<20 {
        let view = type.init(
          frame: NSRect(
            x: 0, y: 0, width: cycle % 2 == 0 ? 320 : 1200, height: cycle % 2 == 0 ? 200 : 750),
          isPreview: cycle % 2 == 0)!
        metal.addSubview(view)
        weak var releasedMetal: MTKView?
        weak var releasedDelegate: AnyObject?
        try autoreleasepool {
          view.startAnimation()
          view.startAnimation()
          var drawableIDs = Set<UInt64>()
          for _ in 0..<5 {
            view.animateOneFrame()
            drawableIDs.insert(
              (view.value(forKey: "diagnosticLastDrawableID") as! NSNumber).uint64Value)
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.04))
          }
          guard drawableIDs.count > 1 else {
            view.stopAnimation()
            throw RenderError.unavailable(
              "FAIL: displayed drawable never changed across five frames")
          }
          // The host can reparent an active preview without another start callback.
          view.removeFromSuperview()
          if cycle % 4 >= 2 {
            view.startAnimation()
            guard !view.subviews.contains(where: { $0 is MTKView }) else {
              throw RenderError.unavailable("FAIL: detached restart allocated a Metal view")
            }
          }
          metal.addSubview(view)
          guard view.subviews.filter({ $0 is MTKView }).count == 1 else {
            throw RenderError.unavailable("FAIL: expected one Metal view after reattachment")
          }
          let prior = view.value(forKey: "diagnosticSubmittedFrames") as! Int
          for _ in 0..<3 {
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.04))
            view.animateOneFrame()
          }
          guard (view.value(forKey: "diagnosticSubmittedFrames") as! Int) > prior else {
            throw RenderError.unavailable("FAIL: reattached preview stopped rendering")
          }
          releasedMetal = view.subviews.first as? MTKView
          releasedDelegate = releasedMetal?.delegate
          view.stopAnimation()
        }
        guard releasedMetal == nil && releasedDelegate == nil else {
          throw RenderError.unavailable("FAIL: stopped saver retains its Metal view or renderer")
        }
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.1))
        // A layer-backed ancestor may keep an implicit CALayer, but a stopped
        // saver must not request its own backing store or retain bitmap contents.
        guard !view.wantsLayer && view.layer?.contents == nil else {
          throw RenderError.unavailable(
            "FAIL: stopped saver retains bitmap contents or requests a backing store")
        }
        let before = view.value(forKey: "diagnosticSubmittedFrames") as! Int
        let time = view.value(forKey: "diagnosticSimulationTime") as! Double
        view.animateOneFrame()
        precondition(before == view.value(forKey: "diagnosticSubmittedFrames") as! Int)
        precondition(time == view.value(forKey: "diagnosticSimulationTime") as! Double)

        weak var detachedMetal: MTKView?
        try autoreleasepool {
          view.startAnimation()
          view.animateOneFrame()
          guard (view.value(forKey: "diagnosticSubmittedFrames") as! Int) > 0 else {
            throw RenderError.unavailable("FAIL: restarted saver does not render")
          }
          detachedMetal = view.subviews.first as? MTKView
          view.removeFromSuperview()
          view.animateOneFrame()
        }
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.1))
        guard detachedMetal == nil else {
          throw RenderError.unavailable(
            "FAIL: detached saver retains Metal resources without stop callback")
        }
        // A stop while detached cancels any pending automatic restart.
        view.stopAnimation()
        view.startAnimation()
        guard view.subviews.isEmpty else {
          throw RenderError.unavailable("FAIL: detached stopped preview allocated a renderer")
        }
        view.stopAnimation()
        metal.addSubview(view)
        view.animateOneFrame()
        guard view.subviews.first(where: { $0 is MTKView }) == nil else {
          throw RenderError.unavailable("FAIL: stopped preview revived on reattachment")
        }
        view.setFrameSize(.zero)
        view.startAnimation()
        view.animateOneFrame()
        view.stopAnimation()
        precondition(view.hasConfigureSheet && view.configureSheet != nil)
        view.removeFromSuperview()
        retainedViews.append(view)
        log.append(
          "cycle \(cycle+1): repeated start, rotating drawables, reattach, stop, late callback, restart, zero size, settings PASS"
        )
      }
      withExtendedLifetime(retainedViews) {}
      try log.joined(separator: "\n").write(
        toFile: argument("--log") ?? "/tmp/ThreeBody-lifecycle.log", atomically: true,
        encoding: .utf8)
    } catch {
      try? String(describing: error).write(
        toFile: argument("--log") ?? "/tmp/ThreeBody-lifecycle.log", atomically: true,
        encoding: .utf8)
    }
    NSApp.terminate(nil)
  }
}
let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
