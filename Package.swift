// swift-tools-version: 6.4

import PackageDescription

let availabilityMacros: [SwiftSetting] = [
    .enableExperimentalFeature("AvailabilityMacro=AsyncAlgorithms 1.0:macOS 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0"),
    .enableExperimentalFeature("AvailabilityMacro=AsyncAlgorithms 1.1:macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, visionOS 2.0"),
    .enableExperimentalFeature("AvailabilityMacro=AsyncAlgorithms 1.2:macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, visionOS 2.0"),
    .enableExperimentalFeature("AvailabilityMacro=AsyncAlgorithms 1.3:macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, visionOS 2.0"),
    .enableExperimentalFeature("StrictConcurrency=complete"),
]

let streamingSettings: [SwiftSetting] = [
    .enableExperimentalFeature("SuppressedAssociatedTypesWithDefaults"),
    .enableExperimentalFeature("LifetimeDependence"),
    .enableExperimentalFeature("Lifetimes"),
    .enableUpcomingFeature("LifetimeDependence"),
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("InferIsolatedConformances"),
    .enableUpcomingFeature("ExistentialAny"),
    .enableUpcomingFeature("MemberImportVisibility"),
    .enableUpcomingFeature("InternalImportsByDefault"),
]

let validationPlatforms: [Platform] = [
    .macOS, .iOS, .tvOS, .watchOS, .visionOS, .macCatalyst, .android, .linux, .custom("freebsd"), .openbsd, .wasi,
]

let package = Package(
    name: "apple-swift-async-algorithms",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "AsyncAlgorithms", targets: ["AsyncAlgorithms"]),
        .library(name: "AsyncStreaming", targets: ["AsyncStreaming"]),
    ],
    traits: [
        .trait(
            name: "UnstableAsyncStreaming",
            description: "AsyncStreaming: readers and writers of spans, which may change in any version"
        )
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/async", branch: "main", traits: ["Deque"]),
        .package(url: "https://github.com/rule-codes/async-sequence", branch: "main", traits: ["Clock"]),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/clock", branch: "main"),
        .package(url: "https://github.com/rule-codes/lock", branch: "main"),
        .package(
            url: "https://github.com/rule-forks/apple-swift-collections",
            branch: "main",
            traits: [.trait(name: "UnstableContainersPreview", condition: .when(traits: ["UnstableAsyncStreaming"]))]
        ),
    ],
    targets: [
        .target(
            name: "AsyncAlgorithms",
            dependencies: [
                .product(name: "Async Channel", package: "async"),
                .product(name: "Async Sequence", package: "async-sequence"),
                .product(name: "Async Sequence Clock", package: "async-sequence"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Clock Concurrency", package: "clock"),
                .product(name: "DequeModule", package: "apple-swift-collections"),
                .product(name: "Lock", package: "lock"),
            ],
            exclude: ["Locking.swift"]
        ),
        .target(
            name: "AsyncStreaming",
            dependencies: [
                .product(name: "BasicContainers", package: "apple-swift-collections", condition: .when(traits: ["UnstableAsyncStreaming"])),
                .product(name: "ContainersPreview", package: "apple-swift-collections", condition: .when(traits: ["UnstableAsyncStreaming"])),
                .product(name: "DequeModule", package: "apple-swift-collections", condition: .when(traits: ["UnstableAsyncStreaming"])),
            ],
            exclude: ["NNNN-async-streaming.md"]
        ),
        .target(
            name: "AsyncSequenceValidation",
            dependencies: [
                .target(name: "_CAsyncSequenceValidationSupport"),
                .target(name: "AsyncAlgorithms"),
                .product(name: "Lock", package: "lock"),
            ]
        ),
        .systemLibrary(name: "_CAsyncSequenceValidationSupport"),
        .target(
            name: "AsyncAlgorithms_XCTest",
            dependencies: [
                .target(name: "AsyncAlgorithms"),
                .target(name: "AsyncSequenceValidation"),
            ]
        ),
        .testTarget(
            name: "AsyncAlgorithmsTests",
            dependencies: [
                .target(name: "AsyncAlgorithms"),
                .target(name: "AsyncSequenceValidation", condition: .when(platforms: validationPlatforms)),
                .target(name: "AsyncAlgorithms_XCTest", condition: .when(platforms: validationPlatforms)),
                .product(name: "Lock", package: "lock"),
            ]
        ),
        .testTarget(
            name: "AsyncStreamingTests",
            dependencies: [
                .target(name: "AsyncStreaming"),
                .product(name: "BasicContainers", package: "apple-swift-collections"),
                .product(name: "ContainersPreview", package: "apple-swift-collections"),
                .product(name: "DequeModule", package: "apple-swift-collections"),
                .product(name: "SpanPreview", package: "apple-swift-collections"),
            ]
        ),
        .testTarget(
            name: "AsyncAlgorithms Fork Tests",
            dependencies: [
                .target(name: "AsyncAlgorithms"),
                .target(name: "AsyncStreaming"),
                .product(name: "BasicContainers", package: "apple-swift-collections", condition: .when(traits: ["UnstableAsyncStreaming"])),
                .product(name: "ContainersPreview", package: "apple-swift-collections", condition: .when(traits: ["UnstableAsyncStreaming"])),
                .product(name: "DequeModule", package: "apple-swift-collections", condition: .when(traits: ["UnstableAsyncStreaming"])),
            ],
            path: "Fork Tests"
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}

// These targets hold Apple's code or Apple's tests, so they build with Apple's own settings. Where an async function runs is part
// of Apple's API, and NonisolatedNonsendingByDefault would change it.
let apple = [
    "AsyncAlgorithms": availabilityMacros,
    "AsyncAlgorithms_XCTest": availabilityMacros,
    "AsyncAlgorithmsTests": availabilityMacros,
    "AsyncSequenceValidation": availabilityMacros,
    "AsyncStreaming": streamingSettings,
    "AsyncStreamingTests": streamingSettings,
]
for target in package.targets {
    if let settings = apple[target.name] { target.swiftSettings = settings }
}
