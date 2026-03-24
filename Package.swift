// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "swift-sexp",
    products: [
        .library(name: "SExpPrinter", targets: ["SExpPrinter"]),
    ],
    targets: [
        .target(
            name: "SExpPrinter",
            swiftSettings: [
                .enableUpcomingFeature("InternalImportsByDefault"),
            ]
        ),
        .testTarget(
            name: "SExpPrinterTests",
            dependencies: ["SExpPrinter"]
        ),
    ]
)
