import AppKit
import IOKit.ps
import MetalKit

// Linear RGB. Each field matches one float4 in the Metal uniform block.
private struct Palette {
  let first, second, third: SIMD4<Float>

  static let options = [
    Palette(
      first: SIMD4(0.13, 0.64, 1, 1), second: SIMD4(1, 0.16, 0.35, 1),
      third: SIMD4(1, 0.61, 0.16, 1)),
    Palette(
      first: SIMD4(0.05, 0.94, 0.69, 1), second: SIMD4(0.49, 0.25, 1, 1),
      third: SIMD4(0.50, 0.83, 1, 1)),
    Palette(
      first: SIMD4(0.34, 0.38, 1, 1), second: SIMD4(1, 0.22, 0.14, 1),
      third: SIMD4(1, 0.76, 0.32, 1)),
    Palette(
      first: SIMD4(0.04, 0.76, 1, 1), second: SIMD4(0.92, 0.20, 0.78, 1),
      third: SIMD4(1, 0.52, 0.34, 1)),
    Palette(
      first: SIMD4(0.14, 0.45, 1, 1), second: SIMD4(0.12, 1, 0.63, 1),
      third: SIMD4(1, 0.72, 0.20, 1)),
  ]
}
private struct GPUUniforms {
  var viewport: SIMD4<Float>
  var camera: SIMD4<Float>
  var style: SIMD4<Float>
  var a: SIMD4<Float>
  var b: SIMD4<Float>
  var c: SIMD4<Float>
  var palette: Palette
}
private struct GPUVertex {
  var point: SIMD4<Float>
  var tangent: SIMD4<Float>  // xy tangent point, z is 0 for the guide or 1…3 for a star
}
enum RenderError: Error { case unavailable(String) }
final class Renderer: NSObject, MTKViewDelegate {
  let device: MTLDevice
  let queue: MTLCommandQueue
  var scene: Scene
  private let newYearPass: MTLRenderPipelineState
  private let maskURL: URL?
  private var masks: MTLTexture?
  private let background: MTLRenderPipelineState
  private let grid: MTLRenderPipelineState
  private let trail: MTLRenderPipelineState
  private let star: MTLRenderPipelineState
  private let horizontal: MTLRenderPipelineState
  private let vertical: MTLRenderPipelineState
  private let composite: MTLRenderPipelineState
  private var benchmarkTarget: MTLTexture?
  private var hdr: MTLTexture?
  private var bloomA: MTLTexture?
  private var bloomB: MTLTexture?
  private var guide: MTLBuffer?
  private var guideID: String?
  private var buffers: [MTLBuffer] = []
  private var slot = 0
  private let inflight = DispatchSemaphore(value: 3)
  private var frameCount = 0
  private let metricLock = NSLock()
  private var gpuTimes: [Double] = []
  private var cpuTimes: [Double] = []
  private(set) var submittedFrames = 0
  private(set) var lastDrawableID: UInt64 = 0
  private(set) var transactionPresentation = false
  private var drawRequested = false
  private var drawSucceeded = false
  private var lowResolutionBloom = false
  private var lastPowerSample = -Double.infinity
  private var batteryPower = false
  // Power source changes need not be polled for every rendered frame.
  private var cachedOnBattery: Bool {
    let now = CACurrentMediaTime()
    if now - lastPowerSample >= 1 {
      batteryPower = Self.onBattery
      lastPowerSample = now
    }
    return batteryPower
  }
  init(scene: Scene, bundle: Bundle) throws {
    assert(MemoryLayout<GPUUniforms>.stride == 9 * 16 && MemoryLayout<GPUVertex>.stride == 2 * 16)
    guard let d = MTLCreateSystemDefaultDevice(), let q = d.makeCommandQueue() else {
      throw RenderError.unavailable("Metal is unavailable")
    }
    device = d
    queue = q
    self.scene = scene
    let library: MTLLibrary
    if let url = bundle.url(forResource: "ThreeBody", withExtension: "metallib") {
      library = try d.makeLibrary(URL: url)
    } else if let source = bundle.url(forResource: "Shaders", withExtension: "metal") {
      library = try d.makeLibrary(source: String(contentsOf: source), options: nil)
    } else {
      throw RenderError.unavailable("Missing bundled Metal shaders")
    }
    func pipeline(
      _ vertex: String, _ fragment: String, format: MTLPixelFormat = .rgba16Float,
      additive: Bool = false
    ) throws -> MTLRenderPipelineState {
      let p = MTLRenderPipelineDescriptor()
      p.vertexFunction = library.makeFunction(name: vertex)
      p.fragmentFunction = library.makeFunction(name: fragment)
      p.colorAttachments[0].pixelFormat = format
      if additive {
        let a = p.colorAttachments[0]!
        a.isBlendingEnabled = true
        a.sourceRGBBlendFactor = .one
        a.destinationRGBBlendFactor = .one
        a.sourceAlphaBlendFactor = .zero
        a.destinationAlphaBlendFactor = .one
      }
      return try d.makeRenderPipelineState(descriptor: p)
    }
    maskURL = bundle.url(forResource: "NewYear", withExtension: "png")
    newYearPass = try pipeline("fullscreen", "newYearFragment", format: .bgra8Unorm_srgb)
    background = try pipeline("fullscreen", "background")
    grid = try pipeline("gridVertex", "gridFragment", additive: true)
    trail = try pipeline("trailVertex", "trailFragment", additive: true)
    star = try pipeline("starVertex", "starFragment", additive: true)
    horizontal = try pipeline("fullscreen", "bloomHorizontal")
    vertical = try pipeline("fullscreen", "bloomVertical")
    composite = try pipeline("fullscreen", "composite", format: .bgra8Unorm_srgb)
    super.init()
    for _ in 0..<3 {
      guard
        let b = d.makeBuffer(
          length: TrailBuffer.capacity * 3 * 6 * MemoryLayout<GPUVertex>.stride,
          options: .storageModeShared)
      else { throw RenderError.unavailable("Trail allocation failed") }
      buffers.append(b)
    }
  }
  static var onBattery: Bool {
    guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
      let type = IOPSGetProvidingPowerSourceType(info)?.takeUnretainedValue()
    else { return false }
    return type as String == kIOPSBatteryPowerValue
  }
  func preferredFPS(pixelCount: Int) -> Int {
    switch scene.settings.quality {
    case .high: return 60
    case .low: return 30
    case .auto:
      return cachedOnBattery || ProcessInfo.processInfo.isLowPowerModeEnabled
        || pixelCount > 8_400_000 ? 30 : 60
    }
  }
  func configure(_ view: MTKView) {
    view.delegate = self
    view.device = device
    view.colorPixelFormat = .bgra8Unorm_srgb
    view.isPaused = true
    view.enableSetNeedsDisplay = false
    view.framebufferOnly = true
    view.clearColor = MTLClearColorMake(0.001, 0.002, 0.005, 1)
    view.autoResizeDrawable = true
  }
  func setTransactionPresentation(_ enabled: Bool, view: MTKView) {
    guard transactionPresentation != enabled else { return }
    drain()
    transactionPresentation = enabled
    view.presentsWithTransaction = enabled
  }
  private func texture(
    _ width: Int, _ height: Int, format: MTLPixelFormat = .rgba16Float, shared: Bool = false
  ) -> MTLTexture? {
    let d = MTLTextureDescriptor.texture2DDescriptor(
      pixelFormat: format, width: width, height: height, mipmapped: false)
    d.usage = [.renderTarget, .shaderRead]
    d.storageMode = shared ? .shared : .private
    return device.makeTexture(descriptor: d)
  }
  private func resize(_ width: Int, _ height: Int) -> Bool {
    let low = scene.settings.quality == .low || (scene.settings.quality == .auto && cachedOnBattery)
    if hdr?.width != width || hdr?.height != height || lowResolutionBloom != low {
      drain()
      lowResolutionBloom = low
      hdr = texture(width, height)
      let divisor = low ? 4 : 2
      bloomA = texture(max(1, width / divisor), max(1, height / divisor))
      bloomB = texture(max(1, width / divisor), max(1, height / divisor))
    }
    return hdr != nil && bloomA != nil && bloomB != nil
  }
  private func uniforms(width: Int, height: Int) -> GPUUniforms {
    let aspect = Double(width) / Double(height)
    let scale = scene.viewScale(aspect: aspect)
    let p = scene.positions
    let b = p.enumerated().map {
      SIMD4<Float>(
        Float($0.element.x), Float($0.element.y), Float(scene.physics.bodies[$0.offset].mass), 0)
    }
    return GPUUniforms(
      viewport: SIMD4(
        Float(width), Float(height), Float(aspect), Float(scale)),
      camera: SIMD4(
        Float(scene.cameraCenter.x), Float(scene.cameraCenter.y), Float(scene.opacity),
        scene.settings.mode == .fabric ? 1 : 0),
      style: SIMD4(
        Float(scene.settings.glow), Float(scene.settings.grid), Float(scene.episodeTime),
        scene.orbit == nil ? 0 : 1),
      a: b[0], b: b[1], c: b[2],
      palette: Palette.options[Int(scene.paletteSeed % UInt64(Palette.options.count))])
  }
  // Immutable closed triangle strip. All three stars share this path.
  private func drawGuide(_ orbit: Orbit, on encoder: MTLRenderCommandEncoder) {
    let n = orbit.points.count
    let count = (n + 1) * 2
    if guideID != orbit.entry.id {
      guard let buffer = device.makeBuffer(
        length: count * MemoryLayout<GPUVertex>.stride, options: .storageModeShared)
      else { return }
      let vertices = buffer.contents().bindMemory(to: GPUVertex.self, capacity: count)
      for i in 0...n {
        let p = orbit.points[i % n]
        let q = p + (orbit.points[(i + 1) % n] - orbit.points[(i + n - 1) % n])
        for j in 0...1 {
          vertices[2 * i + j] = GPUVertex(
            point: SIMD4(Float(p.x), Float(p.y), j == 0 ? -1 : 1, 0.30),
            tangent: SIMD4(Float(q.x), Float(q.y), 0, 0))
        }
      }
      guide = buffer
      guideID = orbit.entry.id
    }
    encoder.setVertexBuffer(guide, offset: 0, index: 1)
    for range in scene.guideSegments {
      // Each segment joins two vertex pairs. Separate strips never bridge unseen arcs.
      encoder.drawPrimitives(
        type: .triangleStrip, vertexStart: range.lowerBound * 2, vertexCount: (range.count + 1) * 2)
    }
  }
  private func writeTrails(buffer: MTLBuffer) -> Int {
    let samples = scene.trails
    guard samples.count > 0 else { return 0 }
    let now = scene.simulationTime
    let tip = TrailSample(positions: scene.positions, time: now)
    let pointer = buffer.contents().bindMemory(
      to: GPUVertex.self, capacity: TrailBuffer.capacity * 18)
    let duration = scene.settings.trailSeconds * Scene.unitsPerSecond
    var count = 0
    for body in 0..<3 {
      // Adjacent segments share the two vertices at their common endpoint.
      func edge(_ index: Int) -> (left: GPUVertex, right: GPUVertex) {
        let sample = index == samples.count ? tip : samples[index]
        let p = sample.positions[body]
        let prev = index == 0 ? p : samples[index - 1].positions[body]
        let next = index + 1 < samples.count ? samples[index + 1].positions[body] : tip.positions[body]
        let tangent = p + (next - prev)
        let age = Float(max(0, min(1, 1 - (now - sample.time) / duration)))
        let left = GPUVertex(
          point: SIMD4(Float(p.x), Float(p.y), -1, age),
          tangent: SIMD4(Float(tangent.x), Float(tangent.y), Float(body + 1), 0))
        var right = left
        right.point.z = 1
        return (left, right)
      }
      var a = edge(0)
      for index in 1...min(samples.count, TrailBuffer.capacity - 1) {
        let b = edge(index)
        pointer[count] = a.left
        pointer[count + 1] = a.right
        pointer[count + 2] = b.left
        pointer[count + 3] = a.right
        pointer[count + 4] = b.right
        pointer[count + 5] = b.left
        count += 6
        a = b
      }
    }
    return count
  }
  @discardableResult func draw(view: MTKView) -> Bool {
    guard view.bounds.width > 0, view.bounds.height > 0, view.window != nil, !view.isHidden else {
      return false
    }
    drawSucceeded = false
    drawRequested = true
    defer { drawRequested = false }
    // MTKView releases currentDrawable only at the end of draw(). Bypassing
    // this lifecycle repeatedly presents the same surface and freezes the screen.
    if transactionPresentation {
      CATransaction.begin()
      CATransaction.setDisableActions(true)
      view.draw()
      CATransaction.commit()
    } else {
      view.draw()
    }
    return drawSucceeded
  }
  func draw(in view: MTKView) {
    // Ignore unsolicited AppKit callbacks after the external host stops ticking.
    guard drawRequested, let drawable = view.currentDrawable else { return }
    lastDrawableID = UInt64(drawable.drawableID)
    drawSucceeded = render(to: drawable.texture, drawable: drawable, wait: false)
  }
  func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
    // Allocate lazily on the next explicit frame, after draining outstanding work.
  }
  func benchmarkFrame(width: Int, height: Int) -> Bool {
    guard width > 0, height > 0, width <= 8192, height <= 8192 else { return false }
    if benchmarkTarget?.width != width || benchmarkTarget?.height != height {
      drain()
      benchmarkTarget = texture(width, height, format: .bgra8Unorm_srgb)
    }
    guard let target = benchmarkTarget else { return false }
    return render(to: target, drawable: nil, wait: false)
  }
  func snapshot(width: Int, height: Int) throws -> NSBitmapImageRep {
    guard width > 0, height > 0, width <= 8192, height <= 8192,
      let target = texture(width, height, format: .bgra8Unorm_srgb, shared: true)
    else { throw RenderError.unavailable("Invalid capture size") }
    guard render(to: target, drawable: nil, wait: true) else {
      throw RenderError.unavailable("Capture render failed")
    }
    let rep = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8,
      samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
      bytesPerRow: width * 4, bitsPerPixel: 32)!
    target.getBytes(
      rep.bitmapData!, bytesPerRow: width * 4, from: MTLRegionMake2D(0, 0, width, height),
      mipmapLevel: 0)
    let data = rep.bitmapData!
    for i in stride(from: 0, to: width * height * 4, by: 4) {
      let b = data[i]
      data[i] = data[i + 2]
      data[i + 2] = b
    }
    return rep
  }
  // The three masks contain intensity, not sRGB color. Generate mipmaps once
  // so the thin lines stay continuous in the System Settings thumbnail.
  private func prepareMasks() {
    guard scene.newYear != nil else {
      masks = nil
      return
    }
    guard masks == nil else { return }
    if let maskURL {
      masks = try? MTKTextureLoader(device: device).newTexture(
        URL: maskURL, options: [.SRGB: false, .generateMipmaps: true])
    }
    if masks == nil {
      scene.disableNewYear()
    } else {
      // In-flight command buffers retain their own textures.
      hdr = nil
      bloomA = nil
      bloomB = nil
      guide = nil
      guideID = nil
    }
  }
  private func render(to target: MTLTexture, drawable: CAMetalDrawable?, wait: Bool) -> Bool {
    let start = CACurrentMediaTime()
    let w = target.width
    let h = target.height
    guard w > 0, h > 0 else { return false }
    prepareMasks()
    if masks == nil && !resize(w, h) { return false }
    guard inflight.wait(timeout: .now()) == .success else { return false }
    guard let command = queue.makeCommandBuffer() else {
      inflight.signal()
      return false
    }
    var u = uniforms(width: w, height: h)
    func pass(_ target: MTLTexture, _ body: (MTLRenderCommandEncoder) -> Void) {
      let p = MTLRenderPassDescriptor()
      p.colorAttachments[0].texture = target
      p.colorAttachments[0].loadAction = .clear
      p.colorAttachments[0].storeAction = .store
      guard let e = command.makeRenderCommandEncoder(descriptor: p) else { return }
      e.setVertexBytes(&u, length: MemoryLayout<GPUUniforms>.stride, index: 0)
      e.setFragmentBytes(&u, length: MemoryLayout<GPUUniforms>.stride, index: 0)
      body(e)
      e.endEncoding()
    }
    if let masks {
      pass(target) { e in
        e.setRenderPipelineState(newYearPass)
        e.setFragmentTexture(masks, index: 0)
        e.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
      }
    } else if let hdr, let bloomA, let bloomB {
      let buffer = buffers[slot]
      slot = (slot + 1) % 3
      let count = writeTrails(buffer: buffer)
      pass(hdr) { e in
        e.setRenderPipelineState(background)
        e.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        if scene.settings.mode == .fabric {
          e.setRenderPipelineState(grid)
          e.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 256 * 256 * 6)
        }
        e.setRenderPipelineState(trail)
        if let orbit = scene.orbit { drawGuide(orbit, on: e) }
        e.setVertexBuffer(buffer, offset: 0, index: 1)
        if count > 0 { e.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: count) }
        e.setRenderPipelineState(star)
        e.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 6, instanceCount: 3)
      }
      pass(bloomA) { e in
        e.setRenderPipelineState(horizontal)
        e.setFragmentTexture(hdr, index: 0)
        e.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
      }
      pass(bloomB) { e in
        e.setRenderPipelineState(vertical)
        e.setFragmentTexture(bloomA, index: 0)
        e.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
      }
      pass(target) { e in
        e.setRenderPipelineState(composite)
        e.setFragmentTexture(hdr, index: 0)
        e.setFragmentTexture(bloomB, index: 1)
        e.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
      }
    }
    if let drawable, !transactionPresentation { command.present(drawable) }
    let cpu = CACurrentMediaTime() - start
    command.addCompletedHandler { [weak self, inflight] cmd in
      if let self {
        self.metricLock.lock()
        if self.gpuTimes.count >= 1800 {
          self.gpuTimes.removeFirst()
          self.cpuTimes.removeFirst()
        }
        self.gpuTimes.append(max(0, cmd.gpuEndTime - cmd.gpuStartTime))
        self.cpuTimes.append(cpu)
        self.metricLock.unlock()
      }
      inflight.signal()
    }
    command.commit()
    if let drawable, transactionPresentation {
      // Apple's transaction contract requires scheduling first, then presenting
      // directly on the drawable on the thread owning the CA transaction.
      command.waitUntilScheduled()
      drawable.present()
    }
    submittedFrames += 1
    if wait {
      command.waitUntilCompleted()
      return command.status == .completed
    }
    return true
  }
  func drain() {
    let c = queue.makeCommandBuffer()
    c?.commit()
    c?.waitUntilCompleted()
  }
  var metrics: String {
    metricLock.lock()
    defer { metricLock.unlock() }
    func p95(_ values: [Double]) -> Double {
      let s = values.sorted()
      return s.isEmpty ? 0 : s[min(s.count - 1, Int(Double(s.count) * 0.95))] * 1000
    }
    return String(
      format: "GPU p95 %.2f ms · CPU p95 %.2f ms · %d frames", p95(gpuTimes), p95(cpuTimes),
      submittedFrames)
  }
}
