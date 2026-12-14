// swift-tools-version: 6.0

import PackageDescription
import AppleProductTypes

let package = Package(
    name: "SeedWorks",
    platforms: [
        .iOS("17.5")
    ],
    products: [
        .iOSApplication(
            name: "SeedWorks",
            targets: ["AppModule"],
            bundleIdentifier: "com.mark.seedworks",
            displayVersion: "13.0",
            bundleVersion: "18",
            appIcon: .placeholder(icon: .gamepad),
            accentColor: .presetColor(.green),
            supportedDeviceFamilies: [
                .pad,
                .phone
            ],
            supportedInterfaceOrientations: [
                .portrait,
                .landscapeRight,
                .landscapeLeft,
                .portraitUpsideDown(.when(deviceFamilies: [.pad]))
            ]
        )
    ],
    targets: [
        .executableTarget(
            name: "AppModule",
            path: ".",
            swiftSettings: [
                .enableUpcomingFeature("BareSlashRegexLiterals")
            ]
        )
    ],
    swiftLanguageModes: [.v5]
)
