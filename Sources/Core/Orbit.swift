import CryptoKit
import Foundation
import Darwin

/// One precomputed period from the Three-Body Catalogue. See Resources/Orbits.txt.
struct Orbit {
  struct Entry: Decodable {
    let id: String
    let title: String
    let source: String
    let period: Double
    let digest: String
  }

  static let count = 12_288
  let entry: Entry
  let points: [V2]
  let extent: V2
  var period: Double { entry.period }

  // The saver runs inside another process. Bundle.main belongs to the host.
  private final class BundleMarker {}
  // Pin the file that matches the manifest, even if an update replaces its path.
  // Each scene owns just the decoded points for its current orbit.
  private static let catalog: (entries: [Entry], file: FileHandle?) = {
    #if SWIFT_PACKAGE
    let bundle = Bundle.module
    #else
    let bundle = Bundle(for: BundleMarker.self)
    #endif
    guard let manifest = bundle.url(forResource: "Orbits", withExtension: "json"),
      let url = bundle.url(forResource: "Orbits", withExtension: "bin"),
      let json = try? Data(contentsOf: manifest),
      let entries = try? JSONDecoder().decode([Entry].self, from: json),
      let file = try? FileHandle(forReadingFrom: url),
      entries.count == 150, (try? file.seekToEnd()) == UInt64(entries.count * count * 8),
      Set(entries.map(\.id)).count == entries.count
    else {
      NSLog("ThreeBody: missing or invalid orbit catalogue, using Figure Eight")
      return ([], nil)
    }
    return (entries, file)
  }()
  static let ids = catalog.entries.map(\.id)

  static func load(id: String) -> Orbit? {
    guard let index = ids.firstIndex(of: id), let file = catalog.file else { return nil }
    let size = count * 8
    var data = Data(count: size)
    // Concurrent displays can read different offsets without sharing a seek position.
    let bytesRead = data.withUnsafeMutableBytes { bytes in
      pread(file.fileDescriptor, bytes.baseAddress, size, off_t(index * size))
    }
    guard bytesRead == size else { return nil }
    let orbit = Orbit(entry: catalog.entries[index], data: data)
    if orbit == nil { NSLog("ThreeBody: skipping invalid orbit %@", id) }
    return orbit
  }

  init?(entry: Entry, data: Data) {
    guard entry.period.isFinite, entry.period > 0, data.count == Self.count * 8,
      SHA256.hash(data: data).map({ String(format: "%02x", $0) }).joined() == entry.digest
    else { return nil }
    self.entry = entry
    points = data.withUnsafeBytes { bytes in
      func coordinate(_ offset: Int) -> Double {
        let bits = bytes.loadUnaligned(fromByteOffset: offset, as: UInt32.self)
        return Double(Float(bitPattern: UInt32(littleEndian: bits)))
      }
      // Positive z points down in the renderer, while catalogue y points up.
      return stride(from: 0, to: bytes.count, by: 8).map { V2(coordinate($0), -coordinate($0 + 4)) }
    }
    // Bound the same perspective projection as the shader at maximum camera drift.
    var bounds = V2.zero
    for p in points {
      let factor = 1.48 / (1 - (p.y + 0.035) * 0.06 - 0.42 * 0.03)
      bounds.x = max(bounds.x, (abs(p.x) + 0.055) * factor)
      bounds.y = max(bounds.y, (abs(p.y) + 0.035) * factor)
    }
    extent = bounds
  }

  func scale(aspect: Double, mode: VisualMode) -> Double {
    let vertical = mode == .fabric ? 0.74 / 0.77 : 0.98 / 0.82
    return max(extent.x / (aspect * 0.85), extent.y * vertical)
  }

  func positions(at time: Double) -> [V2] {
    let n = Self.count
    let phase = time.truncatingRemainder(dividingBy: period) * Double(n) / period
    let index = Int(floor(phase))
    let t = phase - Double(index)
    // Periodic Catmull-Rom. Time spacing preserves the speed changes at close passes.
    return (0..<3).map { body in
      let i = (index + n + body * (n / 3)) % n
      let a = points[(i + n - 1) % n], b = points[i]
      let c = points[(i + 1) % n], d = points[(i + 2) % n]
      let first = (c - a) * 0.5
      let last = (d - b) * 0.5
      let bend = (c - b) * 3 - first * 2 - last
      let cubic = first + last - (c - b) * 2
      return b + (first + (bend + cubic * t) * t) * t
    }
  }
}
