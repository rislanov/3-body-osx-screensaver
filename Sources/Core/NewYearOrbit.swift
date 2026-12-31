import CryptoKit
import Foundation

/// Three distinct tracks on the same 1080 × 1350 canvas as the light masks.
/// Coordinates are in pixels from the top left. See script/make_new_year.py.
struct NewYearOrbit {
  static let period = 51.45050341983547
  private static let count = 24_000
  private let samples: Data

  private final class BundleMarker {}
  static let shared: NewYearOrbit? = {
    #if SWIFT_PACKAGE
    let bundle = Bundle.module
    #else
    let bundle = Bundle(for: BundleMarker.self)
    #endif
    guard let url = bundle.url(forResource: "NewYear", withExtension: "bin"),
      let data = try? Data(contentsOf: url),
      data.count == count * 3 * 8,
      SHA256.hash(data: data).map({ String(format: "%02x", $0) }).joined()
        == "ab2bac086877e70e270ae9825668f16d52cf9a2e2f68ce1804d3ab9953cbf938"
    else {
      NSLog("ThreeBody: invalid New Year orbit, using Figure Eight")
      return nil
    }
    return NewYearOrbit(samples: data)
  }()

  func positions(at time: Double) -> [V2] {
    let phase = time / Self.period * Double(Self.count)
    let frame = Int(phase) % Self.count
    let next = (frame + 1) % Self.count
    let fraction = phase - floor(phase)
    return samples.withUnsafeBytes { bytes in
      func point(_ index: Int) -> V2 {
        let p = bytes.loadUnaligned(fromByteOffset: index * 8, as: SIMD2<Float>.self)
        return V2(Double(p.x), Double(p.y))
      }
      return (0..<3).map { body in
        let a = point(frame * 3 + body)
        return a + (point(next * 3 + body) - a) * fraction
      }
    }
  }
}
