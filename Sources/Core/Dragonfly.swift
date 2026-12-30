import CryptoKit
import Foundation

/// One precomputed period of Šuvakov 20.3934p1-D1c-30-2. See Resources/Dragonfly.txt.
struct Dragonfly {
  static let period = 44.536501608373256
  static let count = 12_288
  let points: [V2]

  // The saver is loaded into another process. Bundle.main belongs to the host.
  private final class BundleMarker {}
  static let shared: Dragonfly? = {
    #if SWIFT_PACKAGE
    let bundle = Bundle.module
    #else
    let bundle = Bundle(for: BundleMarker.self)
    #endif
    guard let url = bundle.url(forResource: "Dragonfly", withExtension: "bin"),
      let data = try? Data(contentsOf: url), let orbit = Dragonfly(data: data)
    else {
      NSLog("ThreeBody: missing or invalid Dragonfly data, using Figure Eight")
      return nil
    }
    return orbit
  }()

  init?(data: Data) {
    guard data.count == Self.count * 8,
      SHA256.hash(data: data).map({ String(format: "%02x", $0) }).joined()
        == "f80b2d2dc59e8b2a62c7b897aaf41bf5c28561aa33bba9960a97e3ca3842a8d1"
    else { return nil }
    points = data.withUnsafeBytes { bytes in
      func coordinate(_ offset: Int) -> Double {
        let bits = bytes.loadUnaligned(fromByteOffset: offset, as: UInt32.self)
        return Double(Float(bitPattern: UInt32(littleEndian: bits)))
      }
      // Positive z points down in the renderer, while catalogue y points up.
      return stride(from: 0, to: bytes.count, by: 8).map { V2(coordinate($0), -coordinate($0 + 4)) }
    }
  }

  func positions(at time: Double) -> [V2] {
    let n = Self.count
    let phase = time.truncatingRemainder(dividingBy: Self.period) * Double(n) / Self.period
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
