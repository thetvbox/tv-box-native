// swift-tools-version: 6.2
import PackageDescription

// Concurrency features shared by every module.
let concurrencyFeatures: [SwiftSetting] = [
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("InferIsolatedConformances"),
    .enableUpcomingFeature("MemberImportVisibility")
]

// Modules run on the main actor unless they say otherwise.
let moduleSettings: [SwiftSetting] = [.defaultIsolation(MainActor.self)] + concurrencyFeatures

// App Intents' property wrappers can't be nonisolated, so the intents module keeps Swift's nonisolated default.
let intentsSettings = concurrencyFeatures

let supabase = Target.Dependency.product(name: "Supabase", package: "supabase-swift")

let package = Package(
    name: "TVBoxKit",
    defaultLocalization: "en",
    platforms: [.iOS("18.0"), .macOS("27.0")],
    products: [
        .library(name: "TVBoxCore", targets: ["TVBoxCore"]),
        .library(name: "TVBoxData", targets: ["TVBoxData"]),
        .library(name: "TVBoxDesignSystem", targets: ["TVBoxDesignSystem"]),
        .library(name: "TVBoxOnboarding", targets: ["TVBoxOnboarding"]),
        .library(name: "TVBoxAuth", targets: ["TVBoxAuth"]),
        .library(name: "TVBoxShell", targets: ["TVBoxShell"]),
        .library(name: "TVBoxNotifications", targets: ["TVBoxNotifications"]),
        .library(name: "TVBoxShowDetail", targets: ["TVBoxShowDetail"]),
        .library(name: "TVBoxSearch", targets: ["TVBoxSearch"]),
        .library(name: "TVBoxHome", targets: ["TVBoxHome"]),
        .library(name: "TVBoxProfile", targets: ["TVBoxProfile"]),
        .library(name: "TVBoxSocial", targets: ["TVBoxSocial"]),
        .library(name: "TVBoxActivity", targets: ["TVBoxActivity"]),
        .library(name: "TVBoxRecap", targets: ["TVBoxRecap"]),
        .library(name: "TVBoxIntents", targets: ["TVBoxIntents"]),
        .library(name: "TVBoxImport", targets: ["TVBoxImport"])
    ],
    dependencies: [
        .package(url: "https://github.com/supabase/supabase-swift", from: "2.55.3")
    ],
    targets: [
        .target(
            name: "TVBoxCore",
            dependencies: [supabase],
            resources: [.process("Resources")],
            swiftSettings: moduleSettings
        ),
        .target(
            name: "TVBoxData",
            dependencies: ["TVBoxCore", supabase],
            resources: [.process("Resources")],
            swiftSettings: moduleSettings
        ),
        .target(name: "TVBoxDesignSystem", resources: [.process("Resources")], swiftSettings: moduleSettings),
        .target(
            name: "TVBoxOnboarding",
            dependencies: ["TVBoxCore", supabase],
            resources: [.process("Resources")],
            swiftSettings: moduleSettings
        ),
        .target(
            name: "TVBoxAuth",
            dependencies: ["TVBoxCore", "TVBoxOnboarding", supabase],
            resources: [.process("Resources")],
            swiftSettings: moduleSettings
        ),
        .target(name: "TVBoxShell", resources: [.process("Resources")], swiftSettings: moduleSettings),
        .target(
            name: "TVBoxNotifications",
            dependencies: ["TVBoxCore", "TVBoxData", supabase],
            resources: [.process("Resources")],
            swiftSettings: moduleSettings
        ),
        .target(name: "TVBoxSearch", dependencies: ["TVBoxData"], resources: [.process("Resources")], swiftSettings: moduleSettings),
        .target(
            name: "TVBoxHome",
            dependencies: ["TVBoxData", "TVBoxIntents"],
            resources: [.process("Resources")],
            swiftSettings: moduleSettings
        ),
        .target(
            name: "TVBoxProfile",
            dependencies: ["TVBoxData", "TVBoxRecap"],
            resources: [.process("Resources")],
            swiftSettings: moduleSettings
        ),
        .target(name: "TVBoxSocial", dependencies: ["TVBoxData"], resources: [.process("Resources")], swiftSettings: moduleSettings),
        .target(name: "TVBoxActivity", dependencies: ["TVBoxData"], swiftSettings: moduleSettings),
        .target(name: "TVBoxRecap", dependencies: ["TVBoxData"], swiftSettings: moduleSettings),
        .target(name: "TVBoxImport", dependencies: ["TVBoxData"], resources: [.process("Resources")], swiftSettings: moduleSettings),
        .target(name: "TVBoxIntents", dependencies: ["TVBoxData"], resources: [.process("Resources")], swiftSettings: intentsSettings),
        .target(
            name: "TVBoxShowDetail",
            dependencies: ["TVBoxCore", "TVBoxData"],
            resources: [.process("Resources")],
            swiftSettings: moduleSettings
        ),
        .target(
            name: "TVBoxTestSupport",
            dependencies: ["TVBoxCore", "TVBoxData", "TVBoxOnboarding", "TVBoxAuth", supabase]
        ),
        .testTarget(name: "TVBoxCoreTests", dependencies: ["TVBoxCore", "TVBoxTestSupport"]),
        .testTarget(name: "TVBoxDataTests", dependencies: ["TVBoxData", "TVBoxCore", "TVBoxTestSupport", supabase]),
        .testTarget(name: "TVBoxOnboardingTests", dependencies: ["TVBoxOnboarding", "TVBoxTestSupport"]),
        .testTarget(name: "TVBoxAuthTests", dependencies: ["TVBoxAuth", "TVBoxOnboarding", "TVBoxTestSupport"]),
        .testTarget(name: "TVBoxShellTests", dependencies: ["TVBoxShell", "TVBoxTestSupport"]),
        .testTarget(name: "TVBoxNotificationsTests", dependencies: ["TVBoxNotifications", "TVBoxData", "TVBoxTestSupport"]),
        .testTarget(name: "TVBoxShowDetailTests", dependencies: ["TVBoxShowDetail", "TVBoxData", "TVBoxCore", "TVBoxTestSupport"]),
        .testTarget(name: "TVBoxSearchTests", dependencies: ["TVBoxSearch", "TVBoxData", "TVBoxTestSupport"]),
        .testTarget(name: "TVBoxHomeTests", dependencies: ["TVBoxHome", "TVBoxIntents", "TVBoxData", "TVBoxTestSupport"]),
        .testTarget(name: "TVBoxProfileTests", dependencies: ["TVBoxProfile", "TVBoxRecap", "TVBoxData", "TVBoxTestSupport"]),
        .testTarget(name: "TVBoxSocialTests", dependencies: ["TVBoxSocial", "TVBoxData", "TVBoxTestSupport"]),
        .testTarget(name: "TVBoxActivityTests", dependencies: ["TVBoxActivity", "TVBoxData", "TVBoxTestSupport"]),
        .testTarget(name: "TVBoxRecapTests", dependencies: ["TVBoxRecap", "TVBoxData", "TVBoxTestSupport"]),
        .testTarget(name: "TVBoxIntentsTests", dependencies: ["TVBoxIntents", "TVBoxData"]),
        .testTarget(
            name: "TVBoxImportTests", dependencies: ["TVBoxImport", "TVBoxData", "TVBoxTestSupport"], resources: [.copy("Fixtures")]
        )
    ],
    swiftLanguageModes: [.v6]
)
