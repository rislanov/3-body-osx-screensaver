import XCTest
@testable import ThreeBodyCore

final class FramePacerTests: XCTestCase {
  func testExtraHostTicksStayAtThirtyFramesPerSecond() {
    for rate in [30, 60, 120] {
      var pacer = FramePacer()
      let count = (0..<(rate * 10)).filter { tick in
        let jitter = tick.isMultiple(of: 2) ? 0.001 : 0
        return pacer.shouldDraw(at: Double(tick) / Double(rate) + jitter)
      }.count
      XCTAssertEqual(count, 300)
    }
  }

  func testUnevenThirtyHzCallbacksDoNotHalveTheFrameRate() {
    for offset in [0.004, 0.006] {
      var pacer = FramePacer()
      let count = (0..<300).filter { tick in
        let jitter = tick.isMultiple(of: 2) ? offset : -offset
        return pacer.shouldDraw(at: 0.01 + Double(tick) / 30 + jitter)
      }.count
      XCTAssertEqual(count, 300)
    }
  }

  func testNoBurstAfterLongPause() {
    var pacer = FramePacer()
    XCTAssertTrue(pacer.shouldDraw(at: 0))
    XCTAssertTrue(pacer.shouldDraw(at: 100))
    XCTAssertFalse(pacer.shouldDraw(at: 100.001))
    XCTAssertFalse(pacer.shouldDraw(at: 100.015))
    XCTAssertTrue(pacer.shouldDraw(at: 100 + 1.0 / 30))
  }
}
