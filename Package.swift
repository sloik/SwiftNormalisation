// swift-tools-version: 5.7
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "SwiftNormalisation",
    products: [
        // Products define the executables and libraries a package produces, and make them visible to other packages.
        .library(
            name: "SwiftNormalisation",
            type: .dynamic,
            targets: ["SwiftNormalisation"]
        ),
    ],
    dependencies: [
        .package(
           url: "https://github.com/pointfreeco/swift-snapshot-testing",
           from: "1.19.7"
         ),
    ],
    targets: [
        // Targets are the basic building blocks of a package. A target can define a module or a test suite.
        // Targets can depend on other targets in this package, and on products in packages this package depends on.
        .target(
            name: "SwiftNormalisation",
            dependencies: [],
            resources: [.copy("PrivacyInfo.xcprivacy")]),
        .testTarget(
            name: "SwiftNormalisationTests",
            dependencies: [
                "SwiftNormalisation",
                .product(name: "SnapshotTesting", package: "swift-snapshot-testing"),
            ]
        ),
    ]
)
