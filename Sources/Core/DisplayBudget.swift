import Foundation

/// Each screen may be hosted in a separate process. Use the desktop display
/// count and the unscaled backing size, never the previous frame's drawable.
struct DisplayBudget {
  let size: CGSize
  let reduceLoad: Bool

  init(size: CGSize, displays: Int, quality: Quality) {
    let pixels = size.width * size.height
    let share = 8_400_000 / CGFloat(max(1, displays))
    let limit: CGFloat
    switch quality {
    case .auto: limit = displays > 1 ? share : .infinity
    case .low: limit = min(2_100_000, share)
    case .high: limit = .infinity
    }
    reduceLoad = pixels > limit
    guard reduceLoad else {
      self.size = size
      return
    }
    let scale = sqrt(limit / pixels)
    self.size = CGSize(
      width: max(1, floor(size.width * scale)), height: max(1, floor(size.height * scale)))
  }
}
