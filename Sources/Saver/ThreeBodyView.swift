import AppKit
import MetalKit
import ScreenSaver

final class ThreeBodyView: ScreenSaverView {
  private var renderer: Renderer?
  private var metalView: MTKView?
  private var lastTime: Double?
  private var active = false
  private var resumePreviewOnAttach = false
  private var engine: NSRunningApplication?
  private var sessionTimer: Timer?

  // The host sends a redundant start to the existing Settings preview when
  // fullscreen begins. Track that overlap separately from owning an Engine.
  private var overlappingEngine: NSRunningApplication?
  private static var lastFullscreenStop: (engine: NSRunningApplication, time: Double)?
  private var recoveryTimer: Timer?
  private var exposureObserver: NSObjectProtocol?
  private var startedIndependently = false
  private var recoveredPreview = false

  private var settingsPanel: SettingsPanel?
  private var optionsConfiguration: SaverSettings.Configuration?
  private var renderedConfiguration: SaverSettings.Configuration?
  private var powerCheck = 0
  private var displayCount = 1
  private var statsStart = 0.0
  private var statsFrames = 0
  private var capturedDiagnostics = false
  private let diagnosticID = UUID().uuidString
  private static var diagnosticCaptures = 0
  private let defaults: UserDefaults = CommandLine.arguments.contains("--lifecycle-test")
    ? UserDefaults(suiteName: SaverSettings.lifecycleID)!
    : ScreenSaverDefaults(forModuleWithName: "studio.threebody.saver")!
  override init?(frame: NSRect, isPreview: Bool) {
    super.init(frame: frame, isPreview: isPreview)
    wantsLayer = true
    layer?.backgroundColor = NSColor.black.cgColor
  }
  required init?(coder: NSCoder) {
    super.init(coder: coder)
    wantsLayer = true
    layer?.backgroundColor = NSColor.black.cgColor
  }
  // ScreenSaverView's default drawing creates a full-size bitmap backing store.
  // This container only needs a solid background; all pixels come from MTKView.
  override var wantsUpdateLayer: Bool { true }
  override func updateLayer() { layer?.backgroundColor = NSColor.black.cgColor }

  private func setup(resumingPreview: Bool) {
    let configuration: SaverSettings.Configuration
    if active {
      guard let renderedConfiguration,
        let update = SaverSettings.current.update(after: renderedConfiguration, in: defaults)
      else { return }
      configuration = update
    } else {
      wantsLayer = true
      layer?.backgroundColor = NSColor.black.cgColor
      configuration = SaverSettings.current.load(defaults)
      shareSettings(configuration)
    }
    // A Settings thumbnail can report isPreview == false. Only full-screen
    // sessions advance the shared deck. The standalone lifecycle harness never does.
    let coversDisplay = window?.screen.map {
      bounds.width >= $0.frame.width && bounds.height >= $0.frame.height
    } ?? false
    let remember = !resumingPreview && !isPreview && (engine != nil || coversDisplay)
      && !CommandLine.arguments.contains("--lifecycle-test")
    let scene = Scene.launch(settings: configuration.settings, history: remember ? defaults : nil)
    if let renderer, let metalView {
      renderer.scene = scene
      renderedConfiguration = configuration
      lastTime = nil
      updateDisplay(renderer, view: metalView)
      return
    }
    do {
      let r = try Renderer(scene: scene, bundle: Bundle(for: Self.self))
      let v = MTKView(frame: bounds, device: r.device)
      v.autoresizingMask = [.width, .height]
      r.configure(v)
      r.setTransactionPresentation(true, view: v)
      updateDiagnosticPresentation(r, view: v)
      addSubview(v)
      metalView = v
      renderer = r
      renderedConfiguration = configuration
      updateDisplay(r, view: v)
    } catch {
      NSLog("ThreeBody renderer unavailable: %@", String(describing: error))
    }
  }
  // The standalone harness can model a shared Engine without locking the Mac.
  @objc var diagnosticEngineRunning = false
  private var runningEngine: NSRunningApplication? {
    if CommandLine.arguments.contains("--lifecycle-test") {
      return diagnosticEngineRunning ? .current : nil
    }
    return NSRunningApplication.runningApplications(
      withBundleIdentifier: "com.apple.ScreenSaver.Engine"
    ).first { !$0.isTerminated }
  }

  override func startAnimation() {
    cancelPreviewRecovery()
    if startedIndependently {
      // The host can start a retained preview again while it is stopped.
      // Remember this overlap too, but never allocate for a detached view.
      guard window != nil else { return }
      overlappingEngine = runningEngine
    }
    startAnimation(resumingPreview: startedIndependently)
  }
  private func startAnimation(resumingPreview: Bool) {
    resumePreviewOnAttach = false
    if engine?.isTerminated == true {
      stopAnimation()
      recordLifecycle("ignored-ended-session")
      return
    }
    if !active && !isPreview && !resumingPreview {
      // Tahoe can label the Settings preview as non-preview. Only bind an
      // Engine that exists when this view starts, never a later fullscreen run.
      engine = runningEngine
    }
    displayCount = NSScreen.screens.count
    setup(resumingPreview: resumingPreview)
    guard !active, renderer != nil else { return }
    startedIndependently = engine == nil
    active = true
    capturedDiagnostics = false
    powerCheck = 0
    if engine != nil {
      let timer = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in
        self?.checkEngineSession()
      }
      sessionTimer = timer
      RunLoop.main.add(timer, forMode: .common)
    }
    recordLifecycle("start")
    statsStart = CACurrentMediaTime()
    statsFrames = renderer?.submittedFrames ?? 0
    NSLog(
      "ThreeBody start preview=%d size=%.0fx%.0f", isPreview ? 1 : 0, bounds.width,
      bounds.height)
    lastTime = nil
    animationTimeInterval = FramePacer.interval
    super.startAnimation()
  }
  private func updateDisplay(_ renderer: Renderer, view: MTKView) {
    let backing = view.convertToBacking(view.bounds).size
    guard backing.width > 0, backing.height > 0 else { return }
    let budget = DisplayBudget(
      size: backing, displays: displayCount, quality: renderer.scene.settings.quality)
    if budget.reduceLoad {
      if view.autoResizeDrawable { view.autoResizeDrawable = false }
      if view.drawableSize != budget.size { view.drawableSize = budget.size }
    } else if !view.autoResizeDrawable {
      view.autoResizeDrawable = true
      view.drawableSize = backing
    }
  }

  override func animateOneFrame() {
    guard active, let r = renderer, let v = metalView, bounds.width > 0, bounds.height > 0,
      let window, !isHidden,
      !recoveredPreview || window.occlusionState.contains(.visible)
    else {
      lastTime = nil
      return
    }
    // A retained thumbnail may receive no new start callback after Apply.
    powerCheck += 1
    if powerCheck % 120 == 0 {
      displayCount = NSScreen.screens.count
      setup(resumingPreview: startedIndependently)
      updateDiagnosticPresentation(r, view: v)
    }
    updateDisplay(r, view: v)
    r.scene.viewportAspect = max(0.25, v.drawableSize.width / max(1, v.drawableSize.height))
    let now = CACurrentMediaTime()
    if let lastTime { r.scene.advance(seconds: now - lastTime) }
    lastTime = now
    r.draw(view: v)
    if !capturedDiagnostics && r.submittedFrames >= 60
      && Bundle(for: Self.self).url(forResource: "DiagnosticsEnabled", withExtension: "txt") != nil
    {
      capturedDiagnostics = true
      captureDiagnostics(r, view: v)
    }
    if now - statsStart >= 60 {
      let frames = r.submittedFrames - statsFrames
      NSLog(
        "ThreeBody heartbeat fps=%.2f sim=%.3f drawable=%llu %@",
        Double(frames) / (now - statsStart), r.scene.simulationTime, r.lastDrawableID, r.metrics)
      statsStart = now
      statsFrames = r.submittedFrames
    }
  }
  private func updateDiagnosticPresentation(_ r: Renderer, view: MTKView) {
    guard
      Bundle(for: Self.self).url(forResource: "DiagnosticsEnabled", withExtension: "txt") != nil,
      let cache = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
    else { return }
    let config = cache.appendingPathComponent("ThreeBodyDiagnostics/presentation-mode.txt")
    let mode = (try? String(contentsOf: config)) ?? "transaction"
    let enabled = !mode.contains("async")
    if r.transactionPresentation != enabled {
      r.setTransactionPresentation(enabled, view: view)
      capturedDiagnostics = false
    }
  }
  // Opt-in development probe. No screen capture, input capture, or network access:
  // this reads only our own scene and writes at most six small captures per host.
  private func captureDiagnostics(_ r: Renderer, view: MTKView) {
    guard Self.diagnosticCaptures < 6 else { return }
    Self.diagnosticCaptures += 1
    guard let cache = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
    else { return }
    let directory = cache.appendingPathComponent("ThreeBodyDiagnostics", isDirectory: true)
    let name = "\(ProcessInfo.processInfo.processIdentifier)-\(diagnosticID)"
    var record: [String: Any] = [
      "version": Bundle(for: Self.self).object(forInfoDictionaryKey: "CFBundleShortVersionString")
        as? String ?? "unknown",
      "time": ISO8601DateFormatter().string(from: Date()),
      "isPreview": isPreview, "active": active, "viewFrame": NSStringFromRect(frame),
      "bounds": NSStringFromRect(bounds), "metalFrame": NSStringFromRect(view.frame),
      "drawableSize": NSStringFromSize(view.drawableSize), "hidden": isHidden,
      "hiddenAncestor": isHiddenOrHasHiddenAncestor, "metalHidden": view.isHidden,
      "windowFrame": window.map { NSStringFromRect($0.frame) } ?? "nil",
      "windowVisible": window?.isVisible ?? false,
      "windowOccluded": !(window?.occlusionState.contains(.visible) ?? false),
      "backingScale": window?.backingScaleFactor ?? 0,
      "episodeSeed": String(r.scene.episodeSeed),
      "sceneOpacity": r.scene.opacity, "simulationTime": r.scene.simulationTime,
      "submittedFrames": r.submittedFrames, "drawableID": r.lastDrawableID,
      "layerOpacity": layer?.opacity ?? -1, "metalLayerOpacity": view.layer?.opacity ?? -1,
      "transactionPresentation": r.transactionPresentation,
      "metrics": r.metrics,
    ]
    do {
      try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
      let width = 1280
      let aspect = max(0.25, view.drawableSize.width / max(1, view.drawableSize.height))
      let bitmap = try r.snapshot(width: width, height: Int(Double(width) / aspect))
      if let png = bitmap.representation(using: .png, properties: [:]) {
        try png.write(to: directory.appendingPathComponent(name + ".png"), options: .atomic)
        record["ownSceneCapture"] = "success"
      }
    } catch { record["error"] = String(describing: error) }
    if let data = try? JSONSerialization.data(
      withJSONObject: record, options: [.prettyPrinted, .sortedKeys])
    {
      try? data.write(to: directory.appendingPathComponent(name + ".json"), options: .atomic)
    }
  }
  // Keep the identity of this launch. A later Engine process must not revive
  // a retained view from the previous session. NSWorkspace notifications omit
  // background apps, so use NSRunningApplication's public termination state.
  private func checkEngineSession() {
    guard active, !isPreview else { return }
    if let engine {
      if engine.isTerminated {
        recordLifecycle("engine-terminated")
        stopAnimation()
      }
    }
  }
  override func viewDidMoveToWindow() {
    super.viewDidMoveToWindow()
    cancelPreviewRecovery()
    if window == nil && active {
      // A host can move a running preview between windows without sending
      // another start. Release GPU resources now and remember only the intent.
      let independent = engine == nil
      recordLifecycle("detached")
      stopAnimation()
      resumePreviewOnAttach = independent
    } else if window != nil && resumePreviewOnAttach {
      startAnimation(resumingPreview: true)
    }
  }
  private func cancelPreviewRecovery() {
    overlappingEngine = nil
    recoveryTimer?.invalidate()
    recoveryTimer = nil
    if let exposureObserver {
      NotificationCenter.default.removeObserver(exposureObserver)
      self.exposureObserver = nil
    }
  }

  private func recoverPreview(after overlap: NSRunningApplication, stoppedAt: Double) {
    guard let window else { return }
    // The host can stop the two views in either order. Require a matching
    // fullscreen teardown within one second, never just an old Engine exit.
    let timer = Timer(timeInterval: 0.25, repeats: true) { [weak self, weak window] timer in
      guard let self, self.recoveryTimer === timer, let window, self.window === window else {
        timer.invalidate()
        return
      }
      guard let peer = Self.lastFullscreenStop, peer.engine == overlap,
        abs(peer.time - stoppedAt) <= 1, self.runningEngine == nil
      else {
        if CACurrentMediaTime() - stoppedAt >= 1 { self.cancelPreviewRecovery() }
        return
      }
      self.cancelPreviewRecovery()
      // Closing the Settings sheet can occlude the window without detaching
      // the view. Await exposure without polling or holding Metal resources.
      self.exposureObserver = NotificationCenter.default.addObserver(
        forName: NSWindow.didChangeOcclusionStateNotification, object: window, queue: .main
      ) { [weak self] _ in self?.resumeVisiblePreview() }
      self.resumeVisiblePreview()
    }
    recoveryTimer = timer
    RunLoop.main.add(timer, forMode: .common)
  }

  private func resumeVisiblePreview() {
    guard exposureObserver != nil, let window, window.isVisible,
      window.occlusionState.contains(.visible), !active, engine == nil,
      runningEngine == nil, !isHiddenOrHasHiddenAncestor, !bounds.isEmpty else { return }
    cancelPreviewRecovery()
    recoveredPreview = true
    startAnimation(resumingPreview: true)
  }

  override func stopAnimation() {
    let overlap = overlappingEngine
    cancelPreviewRecovery()
    // An explicit stop while detached must cancel any pending preview restart.
    resumePreviewOnAttach = false
    guard active || renderer != nil else { return }
    let stoppedAt = CACurrentMediaTime()
    if let engine { Self.lastFullscreenStop = (engine, stoppedAt) }
    recordLifecycle("stop")
    active = false
    recoveredPreview = false
    lastTime = nil
    sessionTimer?.invalidate()
    sessionTimer = nil
    // Retain the launch identity even after release. Tahoe sends startAnimation
    // to old views as well as creating new views for the next Engine process.
    // A view bound to an ended Engine must never allocate another renderer.
    super.stopAnimation()
    metalView?.isPaused = true
    metalView?.delegate = nil
    renderer?.drain()
    metalView?.releaseDrawables()
    metalView?.removeFromSuperview()
    metalView = nil
    renderer = nil
    // The system retains stopped ScreenSaverViews. Release our root backing
    // layer too, otherwise each retained view keeps full-size CA surfaces.
    layer?.contents = nil
    wantsLayer = false
    layer = nil
    recordLifecycle("released")
    if let overlap { recoverPreview(after: overlap, stoppedAt: stoppedAt) }
  }
  deinit {
    sessionTimer?.invalidate()
    recoveryTimer?.invalidate()
    if let exposureObserver { NotificationCenter.default.removeObserver(exposureObserver) }
  }

  private func recordLifecycle(_ event: String) {
    guard
      Bundle(for: Self.self).url(forResource: "DiagnosticsEnabled", withExtension: "txt") != nil,
      let cache = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
    else { return }
    let directory = cache.appendingPathComponent("ThreeBodyDiagnostics", isDirectory: true)
    try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let url = directory.appendingPathComponent(
      "lifecycle-\(ProcessInfo.processInfo.processIdentifier).log")
    let line =
      "\(ISO8601DateFormatter().string(from: Date())) id=\(diagnosticID) event=\(event) preview=\(isPreview) engine=\(engine?.processIdentifier ?? 0) frames=\(renderer?.submittedFrames ?? 0) resources=\(renderer != nil)\n"
    guard let data = line.data(using: .utf8) else { return }
    if !FileManager.default.fileExists(atPath: url.path) {
      try? data.write(to: url)
    } else if let handle = try? FileHandle(forWritingTo: url) {
      defer { try? handle.close() }
      _ = try? handle.seekToEnd()
      try? handle.write(contentsOf: data)
    }
  }
  private func shareSettings(_ configuration: SaverSettings.Configuration) {
    guard SaverSettings.current.canShare(configuration, in: defaults) else { return }
    OptionsHandoff.send(configuration)
  }

  override var hasConfigureSheet: Bool { true }
  override var configureSheet: NSWindow? {
    if let panel = settingsPanel, panel.window.isVisible || panel.window.sheetParent != nil {
      return panel.window
    }
    let configuration = SaverSettings.current.load(defaults)
    optionsConfiguration = configuration
    shareSettings(configuration)
    if settingsPanel == nil {
      settingsPanel = SettingsPanel(
        settings: configuration.settings,
        replay: { [weak self] in
          // A retained thumbnail may still be running the scene from before Apply.
          guard let self, self.renderedConfiguration == self.optionsConfiguration else { return nil }
          return self.renderer?.scene.replaySettings
        }
      ) { [weak self] settings, importing in
        guard let self else { return false }
        guard let previous = self.optionsConfiguration,
          SaverSettings.current.saveOptions(settings, basedOn: previous, in: self.defaults)
        else {
          let latest = SaverSettings.current.load(self.defaults)
          self.optionsConfiguration = latest
          self.settingsPanel?.reload(
            latest.settings, message: "Could not save. Review the latest settings and try again.")
          return false
        }
        self.renderer?.scene.apply(settings, importing: importing)
        let saved = SaverSettings.Configuration(revision: previous.revision, settings: settings.forStorage)
        self.optionsConfiguration = saved
        self.shareSettings(saved)
        self.renderedConfiguration = saved
        self.lastTime = nil
        return true
      }
    } else {
      settingsPanel?.reload(configuration.settings)
    }
    return settingsPanel?.window
  }
  // Accessible to the standalone lifecycle harness; never controls the host process.
  @objc var diagnosticScene: String? { renderer?.scene.settings.scenes.rawValue }
  @objc var diagnosticLastDrawableID: UInt64 { renderer?.lastDrawableID ?? 0 }
  @objc var diagnosticSubmittedFrames: Int { renderer?.submittedFrames ?? 0 }
  @objc var diagnosticSimulationTime: Double { renderer?.scene.simulationTime ?? 0 }
}
