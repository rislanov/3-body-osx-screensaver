import CoreGraphics
import XCTest
@testable import ThreeBodyCore

final class DisplayBudgetTests: XCTestCase {
  func testTwoDisplaysShareAutoBudgetWithoutStretching() {
    let sizes = [CGSize(width: 5120, height: 3414), CGSize(width: 3840, height: 2160)]
    for size in sizes {
      let budget = DisplayBudget(size: size, displays: 2, quality: .auto)
      XCTAssertTrue(budget.reduceLoad)
      XCTAssertLessThanOrEqual(budget.size.width * budget.size.height, 4_200_000)
      XCTAssertEqual(budget.size.width / budget.size.height, size.width / size.height, accuracy: 0.002)
    }
  }

  func testPreserveSingleDisplayHighAndSmallSurfaces() {
    let large = CGSize(width: 5120, height: 2880)
    XCTAssertEqual(DisplayBudget(size: large, displays: 1, quality: .auto).size, large)
    let high = DisplayBudget(size: large, displays: 2, quality: .high)
    XCTAssertEqual(high.size, large)
    XCTAssertFalse(high.reduceLoad)
    for size in [CGSize.zero, CGSize(width: 640, height: 400), CGSize(width: 1920, height: 1080)] {
      let budget = DisplayBudget(size: size, displays: 2, quality: .auto)
      XCTAssertEqual(budget.size, size)
      XCTAssertFalse(budget.reduceLoad)
    }
    let low = DisplayBudget(size: large, displays: 1, quality: .low)
    XCTAssertLessThanOrEqual(low.size.width * low.size.height, 2_100_000)
  }
}
