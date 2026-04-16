// swift-tools-version: 6.1

import PackageDescription

let package = Package(
    name: "swift-sexp",
    platforms: [
        .macOS(.v15),
        .iOS(.v18),
        .tvOS(.v18),
        .watchOS(.v11),
        .visionOS(.v2),
    ],
    products: [
        .library(name: "SExpPrinter", targets: ["SExpPrinter"]),
        .library(name: "SwiftDescription", targets: ["SwiftDescription"]),
    ],
    traits: [
        .trait(
            name: "OpenSwiftUI",
            description: "Enable OpenSwiftUI-specific extensions (Color.Resolved) in SwiftDescription."
        ),
    ],
    dependencies: [
        .package(
            url: "https://github.com/OpenSwiftUIProject/OpenSwiftUI.git",
            branch: "main",
            traits: [
                .trait(name: "default", condition: .when(traits: ["OpenSwiftUI"])),
            ]
        ),
    ],
    targets: [
        .target(
            name: "SExpPrinter",
            swiftSettings: [
                .enableUpcomingFeature("InternalImportsByDefault"),
            ]
        ),
        .target(
            name: "SwiftDescription",
            dependencies: [
                .product(
                    name: "OpenSwiftUICore",
                    package: "OpenSwiftUI",
                    condition: .when(traits: ["OpenSwiftUI"])
                ),
            ],
            swiftSettings: [
                .enableUpcomingFeature("InternalImportsByDefault"),
                .define("OPENSWIFTUI", .when(traits: ["OpenSwiftUI"])),
            ]
        ),
        .testTarget(
            name: "SExpPrinterTests",
            dependencies: ["SExpPrinter"]
        ),
        .testTarget(
            name: "SwiftDescriptionTests",
            dependencies: ["SwiftDescription"]
        ),
    ]
)
