// swift-tools-version: 5.9
import PackageDescription

// The app target links AppKit, so it is built on macOS only.
// Tests stay on BlindersCore and do not start the app.
var targets: [Target] = [
    .target(name: "BlindersCore"),
    .testTarget(
        name: "BlindersCoreTests",
        dependencies: ["BlindersCore"]
    ),
]

#if os(macOS)
targets.append(
    .executableTarget(
        name: "Blinders",
        dependencies: ["BlindersCore"]
    )
)
#endif

let package = Package(
    name: "Blinders",
    platforms: [.macOS(.v14)],
    targets: targets
)
