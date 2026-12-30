// swift-tools-version: 5.9
import PackageDescription

let package = Package(
  name: "ThreeBody", platforms: [.macOS(.v14)],
  products: [.library(name: "ThreeBodyCore", targets: ["ThreeBodyCore"])],
  targets: [
    .target(name: "ThreeBodyCore", path: "Sources/Core",
            resources: [.copy("Resources/Orbits.bin"), .copy("Resources/Orbits.json")]),
    .testTarget(name: "CoreTests", dependencies: ["ThreeBodyCore"], path: "Tests/CoreTests"),
  ])
