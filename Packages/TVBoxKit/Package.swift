// swift-tools-version: 6.2
import PackageDescription

// Concurrency settings shared by every module.
let moduleSettings: [SwiftSetting] = [
    .defaultIsolation(MainActor.self),
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("InferIsolatedConformances"),
    .enableUpcomingFeature("MemberImportVisibility")
]

let supabase = Target.Dependency.product(name: "Supabase", package: "supabase-swift")

let package = Package(
    name: "TVBoxKit",
    defaultLocalization: "en",
    platforms: [.iOS("27.0"), .macOS("27.0")],
    products: [
        .library(name: "TVBoxCore", targets: ["TVBoxCore"]),
        .library(name: "TVBoxDesignSystem", targets: ["TVBoxDesignSystem"]),
        .library(name: "TVBoxOnboarding", targets: ["TVBoxOnboarding"]),
        .library(name: "TVBoxAuth", targets: ["TVBoxAuth"])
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
        .target(name: "TVBoxDesignSystem", swiftSettings: moduleSettings),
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
        .target(name: "TVBoxTestSupport", dependencies: ["TVBoxCore", "TVBoxOnboarding", "TVBoxAuth", supabase]),
        .testTarget(name: "TVBoxCoreTests", dependencies: ["TVBoxCore", "TVBoxTestSupport"]),
        .testTarget(name: "TVBoxOnboardingTests", dependencies: ["TVBoxOnboarding", "TVBoxTestSupport"]),
        .testTarget(name: "TVBoxAuthTests", dependencies: ["TVBoxAuth", "TVBoxOnboarding", "TVBoxTestSupport"])
    ],
    swiftLanguageModes: [.v6]
)
