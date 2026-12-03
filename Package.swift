// swift-tools-version: 5.9
import PackageDescription
let package = Package(
    name: "DesktopAquarium",
    platforms: [.macOS(.v13)],
    products: [.executable(name: "DesktopAquarium", targets: ["DesktopAquarium"])],
    targets: [.executableTarget(name: "DesktopAquarium")]
)
