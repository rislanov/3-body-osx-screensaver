import Foundation

/// One schedule per view. Some hosts can call animateOneFrame more often
/// than requested. Keep a steady cadence through small timer fluctuations.
struct FramePacer {
  static let fps = 30
  static let interval = 1.0 / Double(fps)
  private var next: TimeInterval?
  private var lastCallback: TimeInterval?

  mutating func shouldDraw(at now: TimeInterval) -> Bool {
    let target = next ?? now
    // At the requested cadence a late tick can be followed by an early
    // one. Allow that variation without treating fast host ticks as due.
    let gap = now - (lastCallback ?? now)
    lastCallback = now
    let tolerance = Self.interval * (gap > Self.interval * 0.55 ? 0.4 : 0.2)
    guard now >= target - tolerance else { return false }
    // After a stall, start a new interval instead of drawing missed frames.
    next = (now - target > Self.interval / 2 ? now : target) + Self.interval
    return true
  }
}
